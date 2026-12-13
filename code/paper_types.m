function paper_types

%% Track order
a=load('inputs/paper_types.mat');
b=load('metrics/index.mat');
r=load('metrics/radius_projected.mat');
assert(isequal(a.nd(:),b.nd(:)) && isequal(a.starts(:),b.starts(:)) && isequal(a.ends(:),b.ends(:)))
assert(max(abs(a.radius(:)-r.radius(:)))<1e-6,'Check track order and projected radii')

%% Manuscript types
if isfile('metrics/clustering.mat')
    load('metrics/clustering.mat','k','k5','best')
    assert(best==5,'Check cluster number')
else
    k=a.k;
    k5=a.k5;
end
srcgroup=zeros(1,5);
for j=1:5
    group=unique(k(a.type==j));
    assert(isscalar(group) && isequal(k==group,a.type==j),'Clustering differs from the paper')
    srcgroup(j)=group;
end
type=a.type;
save('metrics/types.mat','k','k5','type','srcgroup')
end
