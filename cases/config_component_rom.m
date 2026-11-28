function cfg=config_component_rom(bladeModes)
%CONFIG_COMPONENT_ROM Transported Craig--Bampton turbine, sectional feedback.
% Structural boundary coordinates are retained; bladeModes is per blade.
% Wind, support motion and operating protocol are configured as in the full model.
if nargin<1,bladeModes=40;end
cfg=config_aeroelastic_snl100();
cfg.aeroelastic.reductionMethod="craig_bampton";
cfg.aeroelastic.bladeModes=bladeModes;
cfg.aeroelastic.modalFrame="corotating";
cfg.aeroelastic.cacheReducedOperators=true;
cfg.run.identifier="snl100_component_rom";
end
