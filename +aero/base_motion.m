function ground=base_motion(time,cfg)
%BASE_MOTION Uniform translation of the support in inertial axes (m, m/s, m/s^2).
ground=struct('displacement',zeros(3,1),'velocity',zeros(3,1),'acceleration',zeros(3,1));
if isfield(cfg,'baseMotionFcn')&&~isempty(cfg.baseMotionFcn),ground=cfg.baseMotionFcn(time);end
for name=["displacement" "velocity" "acceleration"]
    if ~isfield(ground,name)||numel(ground.(name))~=3||any(~isfinite(ground.(name)))
        error('aero:BaseMotion','Base motion must provide three finite inertial vectors.');
    end
    ground.(name)=ground.(name)(:);
end
end
