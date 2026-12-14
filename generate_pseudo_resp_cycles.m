function generate_pseudo_resp_cycles(  )


tempres = 200;
tempdur = 4000;

tframe = floor(tempdur/tempres);
ncycles = 5;

% Nominal respiratory excursion (mm)
SImov = 15;
APmov = 5;
LRmov = 2;

cycleScale = [
    1.00 1.00 1.00
    1.08 0.95 1.10
    0.94 1.05 0.90
    1.05 1.10 0.95
    0.97 0.90 1.05
];

linv = [];

for ic = 1:ncycles

    motion = [SImov APmov LRmov] .* cycleScale(ic,:);

    linv_cycle = genresp(respmov,tframe,motion);

    if ic == 1
        linv = linv_cycle;
    else
        linv = cat(4,linv,linv_cycle);
    end

end



%% generate mixsamp

nframes = tframe*ncycles;

frameIdx = 1:nframes;
frameTimes = (frameIdx-1)*tempres;

nt = nframes;

sigIdx = defseq.demosig(end);

[nr,~] = size(opts.kx);
mixsamp = zeros(nr,np,nc,npar,nt,'single');

for itp = 1:nt

    % Respiratory state across multiple cycles
    respIdx = mod(itp-1,tframe)+1;

    % Corresponding cycle
    cycleIdx = floor((itp-1)/tframe)+1;

    fprintf('Frame %d/%d: t = %d ms, cycle = %d\n', ...
        itp,nt,frameTimes(itp),cycleIdx);

    imPall = model2voximg( ...
        phanimg(:,:,:,itp), ...
        sigevo(sigIdx,:,:));

    mixsamp(:,:,:,:,itp) = voximg2ksp( ...
        imPall,cmap,nval,opts);

end