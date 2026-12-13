function [lo,hi,w]=spn_stage(nd)

t_used=0:0.25:1;
pos=1+(nd(:)-1).*t_used;
lo=floor(pos);
hi=ceil(pos);
w=pos-lo;
end
