function cluster_mhw

%% Daily time series
load('metrics/index.mat','nd')
nd=nd(:);
n=numel(nd);
offset=cumsum([0;nd(1:end-1)]);
X=nan(sum(nd),10);
keys={'sp','temp2m','cloud','mld','wind_speed','latent','sensible','shortwave','longwave','sp_abs'};
seen=false(size(X));
for y=1982:2023
    for m=1:12
        for group={'era','mld'}
            f=load(sprintf('metrics/ts_%s_%04d%02d.mat',group{1},y,m));
            idx=offset(f.rows(:,1))+f.rows(:,2);
            for j=find(isfield(f,keys))
                assert(~any(seen(idx,j)))
                X(idx,j)=f.(keys{j})(:);
                seen(idx,j)=true;
            end
        end
    end
end
assert(all(seen,'all'))

%% Normalisation
norm25=nan(n,10,25);
for i=1:n
    v=X(offset(i)+(1:nd(i)),:);
    v=v./max(abs(v),[],1,'omitnan');
    norm25(i,:,:)=permute(interp1(linspace(0,1,nd(i)),v,linspace(0,1,25),'linear'),[3 2 1]);
end
V=reshape(norm25,n,250);
Z=(V-mean(V,1,'omitnan'))./std(V,0,1,'omitnan');

%% PCA and k-means
[coef,score,latent]=pca(Z);
valid=all(isfinite(score(:,1:50)),2);
scores=score(valid,1:50);
ks=2:10;
rng(123)
dbi=nan(50,numel(ks));
for i=1:50
    ev=evalclusters(scores,'kmeans','DaviesBouldin','KList',ks);
    dbi(i,:)=ev.CriterionValues;
end
[~,j]=min(mean(dbi,1));
best=ks(j);
rng(123)
k=nan(n,1);
k(valid)=kmeans(scores,best);
rng(123)
k5=nan(n,1);
k5(valid)=kmeans(scores,5);
save('metrics/clustering.mat','k','k5','best','ks','dbi','coef','score','latent','valid','norm25','keys','-v7');
end
