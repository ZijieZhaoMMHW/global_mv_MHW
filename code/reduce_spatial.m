function reduce_spatial(j)

%% Lifecycle interpolation
load('metrics/index.mat','nd')
load('metrics/types.mat','k','k5','srcgroup')
n=numel(nd);
[lo,hi,frac]=spn_stage(nd);
numer=zeros(50,50,5,n,'single');
weights=zeros(size(numer),'single');
key=sprintf('v%02d',j);

for mo=1:504
    y=1982+floor((mo-1)/12);
    m=1+mod(mo-1,12);
    a=load(sprintf('composites/stages_%04d%02d.mat',y,m),'event','eventday',key);
    maps=a.(key);
    for v=1:numel(a.event)
        id=a.event(v);
        day_here=a.eventday(v);
        w=(lo(id,:)==day_here).*(1-frac(id,:))+(hi(id,:)==day_here).*frac(id,:);
        for t=find(w>0)
            value=maps(:,:,v);
            ok=isfinite(value);
            value(~ok)=0;
            numer(:,:,t,id)=numer(:,:,t,id)+single(w(t))*value;
            weights(:,:,t,id)=weights(:,:,t,id)+single(w(t))*single(ok);
        end
    end
end
numer(weights<.99999)=nan;
clear weights

%% Composites
best=nan(50,50,5,max(k,[],'omitnan'));
five=nan(50,50,5,5);
for i=1:size(best,4)
    best(:,:,:,i)=mean(numer(:,:,:,k==i),4,'omitnan');
end
for i=1:5
    five(:,:,:,i)=mean(numer(:,:,:,k5==i),4,'omitnan');
end
by_type=best(:,:,:,srcgroup);
n_all=uint16(sum(isfinite(numer),4));
all_events=mean(numer,4,'omitnan');
save(sprintf('composites/mean_%02d.mat',j),'best','five','by_type','all_events','n_all','srcgroup','-v7');
end
