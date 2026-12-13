function fix_sst
oldpath=getenv('OLD_SST');
src=matfile(oldpath); assert(isequal(size(src,'sst_full'),[360 180 14975]));
time=datenum(1982,1,1):datenum(2022,12,31); first=find(time==datenum(2020,2,29)); last=find(time==datenum(2020,12,31));
refdir=getenv('NOAA20');
days=[datenum(2020,1,1) datenum(2020,2,28) datenum(2020,2,29) datenum(2020,3,1) datenum(2020,12,30) datenum(2020,12,31)];
for k=1:numel(days)
 d=days(k); at=find(time==d); reference=read_ref(refdir,d);
 a=src.sst_full(:,:,at); next=src.sst_full(:,:,at+1);
 fprintf('%s old / next: ',datestr(d,29)); disp([err_stats(a,reference) err_stats(next,reference)]);
 if k<=5
   if at>=first, a=next; end
   stats=err_stats(a,reference);
   assert(stats(1)==0 && stats(3)<0.00001,'Archive does not match same spatial interpolation or expected date shift');
 end
end
partial='outputs/sst_1982_2022_calendar2020.part.mat'; copyfile(oldpath,partial,'f');
dest=matfile(partial,'Writable',true);
for d=first:16:last-1
 ix=d:min(d+15,last-1); dest.sst_full(:,:,ix)=src.sst_full(:,:,ix+1);
end
dest.sst_full(:,:,last)=read_ref(refdir,days(end));
outside_days=0; changes=zeros(1,numel(time)); md=zeros(1,numel(time));
for d=1:24:numel(time)
 ix=d:min(d+23,numel(time)); a=src.sst_full(:,:,ix); b=dest.sst_full(:,:,ix);
 different=(a~=b)&~(isnan(a)&isnan(b)); changes(ix)=reshape(sum(sum(different,1),2),1,[]);
 delta=abs(a-b);delta(~isfinite(delta))=0;md(ix)=reshape(max(max(delta,[],1),[],2),1,[]);
 out=time(ix)<datenum(2020,1,1)|time(ix)>datenum(2020,12,31);
 if any(out),assert(isequaln(a(:,:,out),b(:,:,out)));end
 outside_days=outside_days+nnz(out);
end
assert(all(changes(1:first-1)==0) && all(changes(last+1:end)==0));
assert(outside_days==numel(time)-366);
for d=days
 k=find(time==d); stats=err_stats(dest.sst_full(:,:,k),read_ref(refdir,d));
 assert(stats(1)==0 && stats(3)<1e-5);
end
save('outputs/sst_check.mat','changes','md','outside_days','time','first','last');
movefile(partial,'outputs/sst_1982_2022_calendar2020.mat','f');
fprintf('changed days %d outside days identical %d maximum change %.8f\n',nnz(changes),outside_days,max(md));
end
function field=read_ref(folder,d)
file=fullfile(folder,['oisst-avhrr-v02r01.' datestr(d,'yyyymmdd') '.nc']);
lon=double(ncread(file,'lon')); lat=double(ncread(file,'lat')); a=double(squeeze(ncread(file,'sst')));
a(abs(a)>1000)=NaN;
F=griddedInterpolant({lon(:),lat(:)},a,'linear','linear');
field=F({(0.5:359.5)',(-89.5:89.5)'});
end
function s=err_stats(a,b)
ok=isfinite(a)&isfinite(b); e=abs(a(ok)-b(ok)); s=[nnz(xor(isfinite(a),isfinite(b))),median(e),max(e)];
end
