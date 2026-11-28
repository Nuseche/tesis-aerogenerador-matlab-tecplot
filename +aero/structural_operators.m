function op=structural_operators(system,time,needFull)
%STRUCTURAL_OPERATORS LTV projection including exact derivatives of root constraints.
if nargin<3,needFull=false;end
if isfield(system,'reducedCache'),op=aero.cached_modal_operators(system,time,needFull);return,end
s=system;cfg=s.cfg;motion=aero.rotor_motion(time,cfg);w=motion.omega;alpha=motion.alpha;
Kc=s.Kr+w*w*(s.Kspin+s.Kg)+alpha*s.A;Dc=s.Cr+w*s.G;
if cfg.aeroelastic.scope=="isolated_blade"
    Q=speye(s.ndof);T=s.T;Td=sparse(size(T,1),size(T,2));Tdd=Td;
    M=s.M;D=s.C+w*s.G;K=s.Ke+w*w*(s.Kspin+s.Kg)+alpha*s.A;
    base=w*w*s.fspin-alpha*s.bspin;
else
    R=aero.rotation(s.model.rotorAxis.direction*motion.azimuth);Q=speye(s.ndof);
    Q(s.rotatingDofs,s.rotatingDofs)=kron(speye(numel(s.rotatingDofs)/3),sparse(R));
    W=w*s.W;Wd=alpha*s.W;
    M=s.M-s.Mr+Q*s.Mr*Q.';
    D=s.C-s.Cr+Q*(Dc-2*s.Mr*W)*Q.';
    K=s.Ke-s.Kr+Q*(Kc-Dc*W+s.Mr*(W*W-Wd))*Q.';
    base=Q*(w*w*s.fspin-alpha*s.bspin);
    constraint=rigid.rotating_constraint_derivatives(s.model,s.model.rigidBodies,motion.azimuth,w,struct('angularAcceleration',alpha));
    T=constraint.T(:,s.free);Td=constraint.Tdot(:,s.free);Tdd=constraint.Tddot(:,s.free);
end
if cfg.gravity.enabled
    g=repmat([cfg.gravity.vector(:);zeros(3,1)],s.ndof/6,1);
    if cfg.aeroelastic.scope=="isolated_blade"
        R=aero.rotation(s.model.rotorAxis.direction*motion.azimuth);g=kron(speye(s.ndof/6),blkdiag(R.',R.'))*g;
    end
    base=base+M*g;
end
nominalForce=base;
ground=aero.base_motion(time,cfg);
Gamma=kron(speye(s.ndof/6),[eye(3);zeros(3)]);Gamma=Gamma*repmat(eye(3),s.ndof/6,1);
% Ground motion is a uniform inertial translation, distinct from elastic q.
% Its acceleration enters inertia; its velocity enters section relative flow.
if cfg.aeroelastic.scope=="isolated_blade"
    R=aero.rotation(s.model.rotorAxis.direction*motion.azimuth);
    base=base-M*Gamma*(R.'*ground.acceleration);
else
    base=base-M*Gamma*ground.acceleration;
end
op=struct('M',T.'*M*T,'D',T.'*(D*T+2*M*Td),'K',T.'*(K*T+D*Td+M*Tdd), ...
    'baseForce',T.'*base,'T',T,'Tdot',Td,'Tddot',Tdd,'Q',Q,'motion',motion, ...
    'Mfull',M,'Dfull',D,'Kfull',K,'fullBaseForce',base,'nominalForce',nominalForce,'Gamma',Gamma,'ground',ground);
if isfield(s,'modalBasis')
    B=s.modalBasis;Bd=zeros(size(B));Bdd=Bd;
    if isfield(s,'modalFrame')&&s.modalFrame=="corotating"
        ids=s.independentFullDofs;P=Q(ids,ids);Wi=s.W(ids,ids);
        B=P*B;Bd=w*Wi*B;Bdd=(alpha*Wi+w*w*(Wi*Wi))*B;
    end
    % z=B(t)*eta: transport must enter both dynamics and physical recovery.
    Mr=op.M;Dr=op.D;Kr=op.K;Tr=op.T;Tdr=op.Tdot;Tddr=op.Tddot;
    op.M=B.'*Mr*B;op.D=B.'*(Dr*B+2*Mr*Bd);
    op.K=B.'*(Kr*B+Dr*Bd+Mr*Bdd);op.baseForce=B.'*op.baseForce;
    op.T=Tr*B;op.Tdot=Tdr*B+Tr*Bd;
    op.Tddot=Tddr*B+2*Tdr*Bd+Tr*Bdd;
end
rotationRows=reshape(s.model.dofs.node(:,4:6).',[],1);
op.rotationMap=op.T(rotationRows,:);
end
