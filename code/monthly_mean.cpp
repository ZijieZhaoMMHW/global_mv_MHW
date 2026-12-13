// Extract coincident 1-degree target nodes by reading each native compressed chunk once.
#include <netcdf.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <fstream>
#include <stdexcept>
#include <string>
#include <vector>
using std::size_t;
static void check(int rc){if(rc!=NC_NOERR)throw std::runtime_error(nc_strerror(rc));}
static void need(bool ok,const char* msg){if(!ok)throw std::runtime_error(msg);}
static int var(int f,const char* key){int v;check(nc_inq_varid(f,key,&v));return v;}
static std::vector<double> coord(int f,const char* key){
 int d;size_t n;check(nc_inq_dimid(f,key,&d));check(nc_inq_dimlen(f,d,&n));
 std::vector<double> v(n);check(nc_get_var_double(f,var(f,key),v.data()));return v;
}
int main(int argc,char**argv){try{
 need(argc==6,"path, variable, start hour, days, output required");
 int f;check(nc_open(argv[1],NC_NOWRITE,&f));int v=var(f,argv[2]),nd;check(nc_inq_varndims(f,v,&nd));need(nd==3||nd==4,"rank");
 auto lat=coord(f,"latitude"),lon=coord(f,"longitude"),time=coord(f,"time");
 size_t nt=time.size(),ny=lat.size(),nx=lon.size();need(nt==size_t(std::stoi(argv[4])*24)&&nx==1440&&ny==721,"grid");
 for(size_t t=0;t<nt;t++)need(time[t]==std::stoi(argv[3])+t,"hour");
 int level=0;
 if(nd==4){auto lev=coord(f,"level");auto it=std::find(lev.begin(),lev.end(),850.);need(it!=lev.end(),"850 hPa");level=it-lev.begin();}
 int st;size_t shape[4];check(nc_inq_var_chunking(f,v,&st,shape));need(st==NC_CHUNKED,"chunk layout");
 nc_type typ;check(nc_inq_vartype(f,v,&typ));need(typ==NC_SHORT,"packed short");
 short fill;double scale,off;check(nc_get_att_double(f,v,"scale_factor",&scale));check(nc_get_att_double(f,v,"add_offset",&off));check(nc_get_att_short(f,v,"_FillValue",&fill));
 std::vector<int> ym(ny,-1),xm(nx,-1);int cx=0,cy=0;
 for(size_t x=0;x<nx;x++){double z=std::fmod(lon[x]+360.,360.)-.5;int i=std::lround(z);if(i>=0&&i<360&&std::abs(i-z)<1e-8){xm[x]=i;cx++;}}
 for(size_t y=0;y<ny;y++){double z=lat[y]+89.5;int i=std::lround(z);if(i>=0&&i<180&&std::abs(i-z)<1e-8){ym[y]=i;cy++;}}
 need(cx==360&&cy==180,"alignment");
 std::vector<int> sums(nt/24*64800,0);
 // A pressure-level time slice comprises many small spatial chunks. Coalesce their reads.
 size_t ct=shape[0],cyb=ct==1?ny:shape[nd-2],cxb=ct==1?nx:shape[nd-1];
 std::vector<short> buf(ct*cyb*cxb);
 for(size_t t=0;t<nt;t+=ct)for(size_t y=0;y<ny;y+=cyb)for(size_t x=0;x<nx;x+=cxb){
  size_t sz[4]={t,size_t(level),y,x},counts[4]={std::min(ct,nt-t),1,std::min(cyb,ny-y),std::min(cxb,nx-x)};
  if(nd==3){sz[1]=y;sz[2]=x;counts[1]=counts[2];counts[2]=counts[3];}
  check(nc_get_vara_short(f,v,sz,counts,buf.data()));size_t by=counts[nd-2],bx=counts[nd-1];
  for(size_t h=0;h<counts[0];h++)for(size_t j=0;j<by;j++)if(ym[y+j]>=0){
   int* row=sums.data()+((t+h)/24*180+ym[y+j])*360;auto src=buf.data()+(h*by+j)*bx;
   for(size_t i=0;i<bx;i++)if(xm[x+i]>=0){need(src[i]!=fill,"missing target observation");row[xm[x+i]]+=src[i];}
  }
 }
 check(nc_close(f));std::vector<float> out(sums.size());
 for(size_t i=0;i<out.size();i++)out[i]=sums[i]*(scale/24.)+off;
 std::ofstream dest(argv[5],std::ios::binary);dest.write((char*)out.data(),out.size()*sizeof(float));need(dest.good(),"write");
}catch(const std::exception&e){std::fprintf(stderr,"%s\n",e.what());return 1;}return 0;}
