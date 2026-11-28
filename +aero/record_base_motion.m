function [callback,audit]=record_base_motion(time,acceleration,direction)
%RECORD_BASE_MOTION Exactly integrate piecewise-linear acceleration, zero u0,v0.
% No mean removal, baseline correction or amplitude scaling is applied.
t=time(:);a=acceleration(:);direction=direction(:);
assert(numel(t)==numel(a)&&numel(t)>1&&all(diff(t)>0)&&all(isfinite([t;a])));
assert(numel(direction)==3&&all(isfinite(direction))&&abs(norm(direction)-1)<1e-12);
t=t-t(1);h=diff(t);slope=diff(a)./h;v=zeros(size(t));u=v;
for k=1:numel(h)
    v(k+1)=v(k)+h(k)*a(k)+h(k)^2*slope(k)/2;
    u(k+1)=u(k)+h(k)*v(k)+h(k)^2*a(k)/2+h(k)^3*slope(k)/6;
end
callback=@evaluate;
audit=struct('duration_s',t(end),'final_velocity_mps',v(end),'final_displacement_m',u(end), ...
    'baseline','none','interpolation','piecewise linear acceleration, exact polynomial antiderivatives');
    function g=evaluate(x)
        if x<0||x>t(end)+1e-9,error('aero:RecordRange','Base record evaluation outside supplied interval.');end
        k=find(t<=x,1,'last');k=min(k,numel(t)-1);tau=x-t(k);
        g=struct('acceleration',direction*(a(k)+slope(k)*tau), ...
            'velocity',direction*(v(k)+a(k)*tau+slope(k)*tau^2/2), ...
            'displacement',direction*(u(k)+v(k)*tau+a(k)*tau^2/2+slope(k)*tau^3/6));
    end
end
