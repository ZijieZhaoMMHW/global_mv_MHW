function check_paper(folder)

%% Reference composites
if nargin==0
    folder='/scratch/v45/zz6006/mo_paper_8565/valid_depth_spn223/composites';
end
s=load('inputs/paper_types.mat','k','type');
srcgroup=zeros(1,5);
for i=1:5
    srcgroup(i)=unique(s.k(s.type==i));
end

%% All events and manuscript types
for j=1:12
    file=sprintf('mean_%02d.mat',j);
    ref=load(fullfile(folder,file),'all_events','n_all','best');
    out=load(fullfile('composites',file),'all_events','n_all','by_type');
    assert(isequal(ref.n_all,out.n_all),'%s: n_all',file)
    assert(isequaln(ref.all_events,out.all_events),'%s: all_events',file)
    assert(isequaln(ref.best(:,:,:,srcgroup),out.by_type),'%s: by_type',file)
    fprintf('%s OK\n',file)
end
end
