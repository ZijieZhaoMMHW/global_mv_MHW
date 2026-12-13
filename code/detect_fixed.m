function mhw_ts=detect_fixed(temp,mclim,m90,indextocal)

%% MHW
[x_size,y_size,nt]=size(temp);
mhw_ts=NaN(x_size,y_size,nt);

vminDuration=5; vmaxGap=2;

for i=1:x_size
    for j=1:y_size
        if sum(isnan(squeeze(temp(i,j,:))))~=size(temp,3)
            maysum=zeros(size(temp,3),1);
            maysum(squeeze(temp(i,j,:))>=squeeze(m90(i,j,indextocal)))=1;

            trigger=0;
            potential_event=[];
            for n=1:size(maysum,1)
                if trigger==0 && maysum(n)==1
                    start_here=n;
                    trigger=1;
                elseif trigger==1 && maysum(n)==0
                    end_here=n-1;
                    trigger=0;
                    potential_event=[potential_event;[start_here end_here]];
                elseif n==size(maysum,1) && trigger==1 && maysum(n)==1
                    trigger=0;
                    end_here=n;
                    potential_event=[potential_event;[start_here end_here]];
                end
            end
            if ~isempty(potential_event)
                potential_event=potential_event((potential_event(:,2)-potential_event(:,1)+1)>=vminDuration,:);
                if ~isempty(potential_event)
                    gaps=(potential_event(2:end,1) - potential_event(1:(end-1),2) - 1);
                    while min(gaps)<=vmaxGap
                        potential_event(find(gaps<=vmaxGap),2)=potential_event(find(gaps<=vmaxGap)+1,2);
                        loc_should_del=(find(gaps<=vmaxGap)+1);
                        loc_should_del=loc_should_del(~ismember(loc_should_del,find(gaps<=vmaxGap)));
                        potential_event(loc_should_del,:)=[];
                        gaps=(potential_event(2:end,1) - potential_event(1:(end-1),2) - 1);
                    end
                    for le=1:size(potential_event,1)
                        event_here=potential_event(le,:);
                        mcl=squeeze(mclim(i,j,indextocal(event_here(1):event_here(2))));
                        mrow=squeeze(temp(i,j,event_here(1):event_here(2)));
                        manom=mrow-mcl;
                        mhw_ts(i,j,event_here(1):event_here(2))=manom;
                    end
                end
            end
        end
    end
end
end
