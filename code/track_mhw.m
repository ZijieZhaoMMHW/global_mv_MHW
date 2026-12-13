function track_mhw

%% Daily masks
load('metrics/domain.mat','domain','lon','lat','time')
assert(nnz(domain)==29067 && isequal(time,datenum(1982,1,1):datenum(2023,12,31)))
mask=false(360,180,numel(time));
active=zeros(size(time));
for y=1982:2023
    a=load(sprintf('annual/smooth_%d.mat',y));
    idx=find(time>=datenum(y,1,1) & time<datenum(y+1,1,1));
    assert(isequal(a.idx,idx))
    assert(~any(a.mask(:) & ~a.valid(:)) && ~any(a.valid & ~domain,'all'))
    mask(:,:,idx)=a.mask;
    active(idx)=reshape(sum(sum(a.mask,1),2),1,[]);
end
clear a

%% Tracking
nums=25;
commit='1dc229cd1ad05b0082e4f5c1734e9a3c92b5e9a8';
[tracks,audit]=mhwtrack(mask,lon,lat,nums);
assert(all(audit(:,1)==audit(:,2)) && ~any(audit(:,3:6),'all'))
for i=1:numel(tracks)
    tr=tracks(i);
    assert(numel(tr.day)>=5 && all(diff(tr.day)==1))
    for j=1:numel(tr.day)
        pix=sub2ind(size(domain),double(tr.xloc{j}),double(tr.yloc{j}));
        assert(all(mask(pix+(tr.day(j)-1)*numel(domain))))
    end
end

%% Output
start_idx=arrayfun(@(tr)tr.day(1),tracks);
end_idx=arrayfun(@(tr)tr.day(end),tracks);
v=datevec(time(start_idx));
annual_starts=accumarray(v(:,1)-1981,1,[42 1]);
start23=find(time==datenum(2023,1,1));
active23=nnz(end_idx>=start23);
crossing=nnz(start_idx<start23 & end_idx>=start23);
ntracks=numel(tracks);
save('outputs/tracks_oisst_1982_2023_calendar2020.mat','tracks','audit','time','lon','lat','domain','commit','nums','annual_starts','-v7.3');
save('outputs/track_summary_1982_2023.mat','annual_starts','active23','crossing','ntracks','time','active');
fprintf('Tracks %d, days %d\n',ntracks,numel(time))
end
