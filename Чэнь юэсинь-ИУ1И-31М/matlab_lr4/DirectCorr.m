function R=DirectCorr(A,B,maxColumns,verbose)
% Literal four-loop formula; maxColumns permits a timed sample on large maps.
if nargin<3, maxColumns=inf; end
if nargin<4, verbose=true; end
A=double(A); B=double(B); [H,W]=size(A); [h,w]=size(B);
assert(h<=H&&w<=W,'Template must fit inside map');
nx=min(W-w+1,maxColumns); R=zeros(H-h+1,nx);
for x=1:nx
    if verbose, fprintf('Direct column %d/%d\n',x,nx); end
    for y=1:H-h+1
        s=0;
        for dx=1:w
            for dy=1:h
                s=s+A(y+dy-1,x+dx-1)*B(dy,dx);
            end
        end
        R(y,x)=s;
    end
end
end
