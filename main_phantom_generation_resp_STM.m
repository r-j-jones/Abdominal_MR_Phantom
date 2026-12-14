

%% START RESP


%% main_phantom_generation
%
% Preparation for Abdominal_MR_Phantom generation:
% (1) user-defined file name
% (2) sequence type
% (3) sampling trajectory
% (4) FOV and spatial resolution
% (5) sampling lines
% (6) respratory motion file and temporal resolution
% (7) coil sensitivity file and coil numbers
% (8) Fat-water chemical shift frequency
%
%%%%%%%%%% PART 1 %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Define tissue properties and respiratory motion.
% Generate voxelized volumetric mask with indexes.
% ------------------------------------------------
%
%%%%%%%%%% PART 2 %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Define sequence parameters.
% Generate signal evolution using Bloch simulation.
% Generate k-space data for each time frame.
% ------------------------------------------------
%
%%%%%%%%%% PART 3 %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Data reconstruction and gridding
% ------------------------------------------------
%
% -----------------------------------------------------------------------------------------
% Realistic 4D abdominal phantom for magnetic resonance imaging
% Wei-Ching (Tina) Lo
% wxl317@case.edu
% Case Western Reserve University
% July 2018
% -----------------------------------------------------------------------------------------
 
clear; 
% close all;
% clc;


% Define coil sensitivity map
coilmap = 'origcmap.mat';
% nc = 4; % # of coils

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%% PART 1 %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
datapath = fileparts(mfilename('fullpath'));
if ~isempty(datapath)
    cd(datapath)
    addpath(genpath(datapath));
end

% Load defined tissue properties: T1, T2, ADC, PDFF
tissueprop = tissueproperty;

% File name
saverootdir = '/Users/robertjones/Desktop/F26/MR-sim';
savedir = fullfile(saverootdir,'stm-sim-data');
if ~exist(savedir,'dir'), mkdir(savedir); end
savename = 'abdominal_resp_sim';
phan_savename = 'abdominal_resp_GA_SOS';


% Sequence
sigtype = 'SpoiledGradientEchoWithFatSat'; %'SpoiledGradientEcho';

if strcmp(sigtype,'SpoiledGradientEchoWithFatSat')
    sigtag = 'spGEfs';
elseif strcmp(sigtype,'SpoiledGradientEcho')
    sigtag = 'spGE';
end


% Trajectory
samptraj = 'radial';
% samptraj = 'cartesian';

% Spatial dimensions
fov = 420;          % mm
mtx = 128;          % XY matrix size
npar = 64;           % Z partitions
slthick = 3;         % mm

% Sampling
np_radial = mtx; %128;
np_cartesian = mtx;
np_spiral = 48;
nset = 1;
sampmode = 'demo';

% Respiratory motion
respmotion = 'respmov.mat';
load(respmotion,'respmov');

tempres = 200;       % Respiratory motion frame interval (ms)
tempdur = 4000;      % Respiratory cycle duration (ms)

SImov = 15;          % SI excursion (mm)
APmov = 5;         % AP excursion (mm)
LRmov = 2;           % LR excursion (mm)

respParams = [SImov APmov LRmov];

tframe = floor(tempdur/tempres);
linv = genresp(respmov,tframe,[SImov APmov LRmov]);

fprintf('Number of respiratory frames: %d\n',tframe);


% Synthetic coil sensitivities
nc = 12;

% Fat-water chemical shift
FWshift = 220;


% Generate voxelized volumetric masks
xmax = round((fov/420)*256/2);
xmin = -xmax + 1;

xpts = linspace(xmin, xmax, mtx);
ypts = linspace(xmin, xmax, mtx);

assert(numel(xpts) == mtx);
assert(numel(ypts) == mtx);

zpts = linspace( ...
    round(-npar*slthick/3+35), ...
    round(npar*slthick/3+35), ...
    npar);


%% Phantom anatomy template

phanTag = sprintf('_FOV-%d_mtx-%d_npar-%d_zres-%d', ...
    fov,mtx,npar,slthick);
phanimgFile = [savedir filesep phan_savename '_phanimg-resp' phanTag '.mat'];
if exist(phanimgFile,'file')
    load(phanimgFile,'phanimg');
    fprintf('Phantom loaded\n');
else
    phanimg = mesh2model(tissueprop,linv,xpts,ypts,zpts);       
    save(phanimgFile,'phanimg','-v7.3')
    fprintf('Phantom generation done\n');
end


if 0 == 1

    % % Show phantom images
    % showimg(phanimg);title('Indexed phantom images: axial plane');
    % fig00 = gcf;
    % set(fig00,'Position',[267 135 769 736]);
    
    
    % phantom map - axial gif
    gifname = [savedir filesep sprintf('phan-gif_%s_axial_resp-phase-1.gif',phanTag)];
    im_g = gif_image_garsos(gifname, squeeze(phanimg), 15, 0.2);
    
    gifname = [savedir filesep sprintf('phan-gif_%s_axial_resp-phase-loop.gif',phanTag)];
    im_g = gif_image_garsos(gifname, squeeze(phanimg(:,:,33,:)), 15, 0.2);
    
    gifname = [savedir filesep sprintf('phan-gif_%s_cor_resp-phase-loop2.gif',phanTag)];
    % im_g = gif_image_garsos(gifname, squeeze(phanimg(100,:,:,:)), 15, 0.2);
    
    phangifdata = ((imrotate( squeeze(phanimg(90,:,:,:)) ,90)));
    phangifdata = imresize(phangifdata,[64*3,200*2.5]);
    im_g = gif_image_garsos(gifname, ...
        phangifdata, ...
        15, 0.2);
    
    gifname = [savedir filesep sprintf('phan-gif_%s_sag_resp-phase-loop2.gif',outTag)];
    % im_g = gif_image_garsos(gifname, squeeze(phanimg(100,:,:,:)), 15, 0.2);
    
    phangifdata = ((imrotate( squeeze(phanimg(:,90,:,:)) ,90)));
    phangifdata = imresize(phangifdata,[64*3,200*2.5]);
    im_g = gif_image_garsos(gifname, ...
        phangifdata, ...
        15, 0.2);

end

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%% PART 2 %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% prepare FFT/NUFFT
if strcmp(samptraj,'cartesian')
    np = np_cartesian;
elseif strcmp(samptraj,'radial')
    np = np_radial;
elseif strcmp(samptraj,'spiral')
    np = np_spiral;
end


%%%% CHECK IF RESULTS EXIST

forceUpdate = true;

if strcmp(samptraj,'radial')
    outTag = sprintf('_FOV-%d_mtx-%d_npar-%d_zres-%d_nspoke-%d_seq-%s_traj-%s_nresp-%d', ...
        fov,mtx,npar,slthick,np,sigtag,samptraj,tframe);
elseif strcmp(samptraj,'cartesian')
    outTag = sprintf('_FOV-%d_mtx-%d_npar-%d_zres-%d_nframe-%d_seq-%s_traj-%s_nresp-%d', ...
        fov,mtx,npar,slthick,np,sigtag,samptraj,tframe);
end
sampFile = [savedir filesep savename '_mixsamp' outTag '.mat'];

if exist(sampFile,'file') && ~forceUpdate
    load(sampFile, ...
        'mixsamp','kx','ky','dcf','angles','cmap', ...
        'seqparam','defseq','opts','sigtype','samptraj', 'np_radial', ...
        'fov','mtx','npar','np','nc');

    fprintf('Data acquisition loaded\n');


else
    
    
    switch samptraj
        case 'radial'
            opts = prepareNUFFT(mtx,np,samptraj,'goldenAngle_360','fov',fov,'FWshift',FWshift);
        case 'cartesian'
            opts = prepareNUFFT(mtx,np,samptraj, ...
                'goldenAngle_360','fov',fov,'FWshift',FWshift);
    end


    %% Create / Load coil maps

    % Generate dynamic k-space
    [nr,~] = size(opts.kx);

    outCoilTag = sprintf('_CoilMaps_FOV-%d_nr-%d_np-%d_nz-%d_nc-%d',...
        fov,nr,np,npar,nc);
    coilmapOnlyFile = [savedir filesep savename outCoilTag '.mat'];

    if exist(coilmapOnlyFile,'file')
        fprintf('-loading cmaps\n');
        
        load(coilmapOnlyFile,'cmap')
    
    else
        % Load in-vivo/simulated coil sensitivity maps
        % load(coilmap);
        % cmap = gencmap([mtx mtx npar],nc,origcmap);
        cmap = gencmap([mtx mtx npar],nc);
    
        save(coilmapOnlyFile, ...
            'cmap', ...          % Coil sensitivity maps
            '-v7.3');

    end
    
    % Sequence parameters
    [seqparam,defseq] = setseqparam(sigtype,[np npar nset],sampmode);
    
    % Use the final (steady-state) signal evolution for every frame.
    % This keeps the tissue signal constant while the phantom moves.
    sigIdx = defseq.demosig(end);
    
    % Generate one dynamic frame every tempres milliseconds.
    % tframe was defined earlier as floor(tempdur/tempres).
    frameIdx = 1:tframe;
    frameTimes = (frameIdx - 1) * tempres;
    nt = numel(frameIdx);
    
    fprintf('Number of dynamic k-space frames: %d\n',nt);
    fprintf('Temporal resolution: %d ms\n',tempres);
    fprintf('Total simulated duration: %d ms\n',nt*tempres);


    %% Run bloch sim

    outSigevoTag = sprintf('_Sigevo_FOV-%d_nr-%d_np-%d_nz-%d_nc-%d',...
        fov,nr,np,npar,nc);
    sigevoOnlyFile = [savedir filesep savename outSigevoTag '.mat'];

    if exist(sigevoOnlyFile,'file')
        fprintf('-loading cmaps\n');
        
        load(sigevoOnlyFile,'sigevo')
    
    else
        % Bloch simulation
        sigevo = gensigevo(tissueprop,seqparam);
    
        save(sigevoOnlyFile, ...
            'sigevo','seqparam','sigtype','np', 'npar', 'nset','sampmode','defseq', ...          % Coil sensitivity maps
            '-v7.3');

    end

    if 0 == 1

        set(gcf,'Position',[817 120 665 322]);
        set(gca,'FontSize',15);
        title(sprintf('Signal evolution - %s',sigtype));
        ylabel('Mxy');
        xlabel('Excitation nb.');
        
        figname = [savedir filesep sprintf('sigevo_%s_resp.png',outTag)];
        print(gcf,figname,'-dpng','-r300');
    end


    % Generate dynamic k-space
    [nr,~] = size(opts.kx);
    
    mixsamp = zeros(nr,np,nc,npar,nt,'single');
    nval = 0;
    
    for itp = 1:nt
    
        % Respiratory state corresponding to this time frame
        respIdx = mod(frameIdx(itp)-1,tframe)+1;
    
        fprintf('Frame %d/%d: t = %d ms, respiratory state = %d/%d\n', ...
            itp,nt,frameTimes(itp),respIdx,tframe);
    
        % Generate phantom image at this respiratory state
        tic;
        imPall = model2voximg( ...
            phanimg(:,:,:,respIdx), ...
            sigevo(sigIdx,:,:));
    
        fprintf(' - model2voximg completed [%.2f s]\n',toc);
    
        % Generate k-space
        tic;
        mixsamp(:,:,:,:,itp) = voximg2ksp(imPall,cmap,nval,opts);
    
        fprintf(' - voximg2ksp completed [%.2f s]\n',toc);
    
    end
    % save([savename '_mixsamp.mat'],'mixsamp','-v7.3')
    

    %% Save parameters
    kx = opts.kx;
    ky = opts.ky;
    dcf = opts.wib;
    
    %% Get kspace sampling trajectory coordinates
    if strcmp(samptraj,'radial')
        
        goldenRatio = (1 + sqrt(5))/2;
        goldenAngle = 180/goldenRatio;
        angles = mod((0:np-1)*goldenAngle,360);

        %% Generate 3D radial stack-of-stars trajectory

        [nr,nspokes] = size(opts.kx);
        
        % In-plane coordinates (cycles/mm)
        kx = opts.kx / opts.fov;
        ky = opts.ky / opts.fov;
        
        % Partition encoding
        FOVz = npar * slthick;
        
        kz = (-floor(npar/2):ceil(npar/2)-1) / FOVz;
        
        % Expand coordinates across all partitions
        kx3 = repmat(kx, [1 1 npar]);
        ky3 = repmat(ky, [1 1 npar]);
        kz3 = repmat(reshape(kz, [1 1 npar]), [nr nspokes 1]);
        
        % Flatten into Q x 3 trajectory
        ktraj = [kx3(:), ky3(:), kz3(:)];
        
        % Density compensation weights
        dcf2d = reshape(opts.wib, nr, nspokes);
        dcf3d = repmat(dcf2d, [1 1 npar]);
        dcf = dcf3d(:);
        
        fprintf('Trajectory dimensions: %s\n', mat2str(size(ktraj)));
        fprintf('Number of samples: %d\n', size(ktraj,1));

    elseif strcmp(samptraj,'cartesian')

        angles = [];

        %% Cartesian 3D trajectory

        kx1d = (-floor(mtx/2):ceil(mtx/2)-1) / fov;
        ky1d = (-floor(mtx/2):ceil(mtx/2)-1) / fov;
        
        FOVz = npar * slthick;
        kz1d = (-floor(npar/2):ceil(npar/2)-1) / FOVz;
        
        [kx3,ky3,kz3] = ndgrid(kx1d,ky1d,kz1d);
        
        ktraj = [kx3(:), ky3(:), kz3(:)];
        
        % Fully sampled Cartesian data: uniform sampling weights
        dcf = ones(size(ktraj,1),1,'single');


    end

    %% imaging params

    voxelSize = [fov/mtx, fov/mtx, slthick];
    FOV = [fov, fov, npar*slthick];

    %% Save coil maps and parameters
    
%     mixsamp = zeros(nr,np,nc,npar,nt,'single');

    outKTag = sprintf('_FOV-%d_nr-%d_np-%d_nz-%d_nc-%d_traj-%s',...
        fov,nr,np,npar,nc,samptraj);

    %% Save STM-ready simulation dataset

    frameTimes = (0:nt-1) * tempres;  % milliseconds
    trajectoryType = samptraj;

    % Save the coil maps and parameters
    coilmapFile = [savedir filesep savename '_CoilMaps+Params' outKTag '.mat'];

    save(coilmapFile, ...
        'FOV','voxelSize',...
        'kx3','ky3','kz3',...
        'ktraj', ...         % Q x 3 trajectory
        'dcf', ...           % Density compensation
        'cmap', ...          % Coil sensitivity maps
        'frameTimes', ...    % Frame times (ms)
        'tempres', ...       % Temporal resolution
        'fov','FOVz', ...    % Spatial FOV
        'mtx','npar','nc','np', ...
        'trajectoryType', ...
        '-v7.3');


    % Save the coil maps and parameters
    coilmapFile = [savedir filesep savename '_All-Params' outKTag '.mat'];

    save(coilmapFile, ...
        'FOV','voxelSize',...
        'kx3','ky3','kz3',...
        'ktraj', ...         % Q x 3 trajectory
        'dcf', ...           % Density compensation
        'frameTimes', ...    % Frame times (ms)
        'tempres', ...       % Temporal resolution
        'fov','FOVz', ...    % Spatial FOV
        'mtx','npar','nc','np', ...
        'trajectoryType', ...
        'kx','ky','dcf','angles', ...
        'seqparam','defseq','opts','sigtype','samptraj', ...
        'fov','mtx','npar','nr','np','nc','nt',...
        'tempdur','tframe','linv','respParams','-v7.3');


    

    % Save the k-space data
    for respIndex = 1:nt
        fprintf('saving resp phase %d..\n',respIndex);
        outTag = sprintf('%s_RespPhase-%d_time-%dms', ...
            outKTag,respIndex,frameTimes(respIndex));
        sampFile = [savedir filesep savename '_mixsamp' outTag '.mat'];
        mixsampData = mixsamp(:,:,:,:,respIndex);
        if ~exist(sampFile,'file') || forceUpdate
            save(sampFile, ...
                'mixsampData','-v7.3');
        end
    end

    fprintf('Data acquisition done\n');
end

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%% PART 3 %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Convert 4D phantom k-space to images
reconimg = ksp2img(mixsamp,opts,cmap);
fprintf('Data reconstruction done\n');




%% Save recon image

% outKTag = sprintf('_FOV-%d_nr-%d_np-%d_nz-%d_nc-%d_traj-%s',...
%         fov,nr,np,npar,nc,samptraj);

fprintf('saving reconimg data..\n');
for respIndex = 1:nt
    fprintf('saving resp phase %d..\n',respIndex);
    outTag = sprintf('%s_RespPhase-%d_time-%dms', ...
        outKTag,respIndex,frameTimes(respIndex));
    imgFile = [savedir filesep savename '_reconimg' outTag '.mat'];
    reconimgData = reconimg(:,:,:,respIndex);
    if ~exist(imgFile,'file') || forceUpdate
        fprintf(' %s \n',imgFile);
        save(imgFile, ...
            'reconimgData','-v7.3');
    end
end


%% Plot stuff


% % Show phantom images
% showimg(reconimg(:,:,round(npar/2),:));colormap(gray);title('Reconstructed phantom images: axial plane')
% showimg(imrotate(squeeze(reconimg(round(mtx/2),:,:,:)),90));colormap(gray);title('Reconstructed phantom images: frontal plane')
% 
showimg(reconimg(:,:,round(npar/2),:));colormap(gray);title('Reconstructed phantom images: axial plane');
set(gca,'FontSize',15);
colorbar;
set(gcf,'Position',[780 116 673 632]);
figname = [savedir filesep sprintf('reconimg-montage_%s.png',outTag)];
print(gcf,figname,'-dpng','-r300');




% recon image - axial gif
gifname = [savedir filesep sprintf('reconimg-gif_%s_axial_resp.gif',outTag)];
im_g = gif_image_garsos(gifname, squeeze(abs(reconimg(:,:,round(npar/2),:))), max(abs(reconimg(:))), 0.2);

% recon image - coronal gif
gifname = [savedir filesep sprintf('reconimg-gif_%s_sag_resp.gif',outTag)];
gifdat = squeeze(abs(reconimg(50,:,:,:)));
% im_g = gif_image_garsos(gifname, flipud(permute(gifdat,[3 1 2])), max(abs(reconimg(:))), 0.2);
im_g = gif_image_garsos(gifname, gifdat, max(abs(reconimg(:))), 0.2);



% GAR Angle
if strcmp(samptraj,'radial')
    fig0 = figure;
    plot(angles,'.-');
    xlabel('Spoke number');
    ylabel('Angle (degrees)');
    title('Golden-angle spoke ordering');
    set(gca,'FontSize',15);
    figname = [savedir filesep sprintf('gar-angle_%s_resp.png',outTag)];
    print(fig0,figname,'-dpng','-r300');
    close(fig0);

end


% Traj
fig1 = figure;
plot(kx,ky,'k');
axis equal;
xlabel('k_x');
ylabel('k_y');
switch samptraj
    case 'radial'
        title('Golden-angle radial trajectory');
    case 'cartesian'
        title('Cartesian trajectory');
end
set(gca,'FontSize',15);
figname = [savedir filesep sprintf('traj_%s_resp.png',outTag)];
print(fig1,figname,'-dpng','-r300');


% Coils
fig2 = figure('position', [378 168 658 703],'color','w');
for c = 1:nc
    subplot(4,3,c);
    imagesc(abs(cmap(:,:,c,round(npar/2))));
    axis image off;
    title(['Coil ' num2str(c)]);
    set(gca,'FontSize',15); colorbar;
%     clim([0 0.6]);
end
figname = [savedir filesep sprintf('coils_%s_resp.png',outTag)];
print(fig2,figname,'-dpng','-r300');


% Show phantom images
showimg(phanimg);title('Indexed phantom images: axial plane');
fig00 = gcf;
set(fig00,'Position',[267 135 769 736]);
set(gca,'FontSize',15);
figname = [savedir filesep sprintf('phan-montage_%s_resp.png',outTag)];
print(fig00,figname,'-dpng','-r300');


close(fig00);
close(fig1);
close(fig2);

disp('done');



%% Plot resp self navigator for radial

if strcmp(samptraj,'radial')
    [nr,np,nc,npar,nt] = size(mixsamp);
    
    % Find the readout sample closest to kx=0, ky=0 for each spoke
    kxy = hypot(kx,ky);
    [~,k0idx] = min(kxy,[],1);
    
    % Extract central k-space samples
    % Dimensions: spokes x coils x partitions
%     k0 = complex(zeros(np,nc,npar,'like',mixsamp));
    k0 = complex(zeros(np,nc,npar,nt,'like',mixsamp));
    
    for ispoke = 1:nt
%         k0(ispoke,:,:) = reshape( ...
%             mixsamp(k0idx(ispoke),ispoke,:,:,1), ...
%             [1 nc npar]);
        k0(:,:,:,ispoke) = reshape( ...
            mixsamp(k0idx(ispoke),:,:,:,ispoke), ...
            [np nc npar 1]);
    end


%     % 1D inverse Fourier transform along partition dimension
%     nav = ifftshift(ifft(ifftshift(k0,3),[],3),3) ...
%           * sqrt(npar);


nav = fftshift( ...
    ifft(ifftshift(k0,3),[],3),3);

% Optional normalization
nav = nav * sqrt(npar);

    figure('Color','w');
    
    for c = 1 %:nc
    
%         subplot(2,2,c);
        figure('Color','w');
    
        % Transpose so Z is vertical and spoke number is horizontal
        navImg = abs(squeeze(nav(:,c,:))).';
    
        imagesc(1:np,1:npar,navImg);
    
        axis image;
        axis xy;
        colormap gray;
        colorbar;
    
        xlabel('Spoke number');
        ylabel('Partition / Z position');
    
        title(sprintf('Coil %d',c));
    
    end




    figure('Color','w');

for c = 1:nc

    subplot(2,2,c);

    navImg = abs(squeeze(nav(:,c,:))).';

    navImg = navImg ./ max(navImg(:));

    imagesc(navImg);

    axis image;
    axis xy;
    colormap gray;
    colorbar;

    xlabel('Spoke number');
    ylabel('Partition');

    title(sprintf('Coil %d',c));

end


end









