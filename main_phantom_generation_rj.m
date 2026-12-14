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



%{
savename = 'abdominal_static_GA_SOS';

sigtype = 'SpoiledGradientEcho';
samptraj = 'radial';

% Spatial resolution
fov = 420;        % mm
mtx = 96;         % XY matrix size
npar = 12;        % number of Cartesian Z partitions
slthick = 3;      % mm

% Radial acquisition
np_radial = 128;  % number of golden-angle spokes
np_cartesian = 96;
np_spiral = 48;

sampmode = 'demo';
nset = 1;

% No respiratory motion
respmotion = 'respmov.mat';
tempres = 400;
tempdur = 4000;
SImov = 0;
APmov = 0;
LRmov = 0;

% Synthetic multicoil sensitivities
nc = 4;

FWshift = 220;
%}



% % Define file name
% savedir = '/Users/robertjones/Desktop/F26/MR-sim';
% if ~exist(savedir,'dir'), mkdir(savedir); end
% savename = 'abdominal_static_GA_SOS';

% % Define sequence parameters:
% % 'SpoiledGradientEcho' => T1-weighted image
% % 'SpoiledGradientEchoWithFatSat' => Perfusion-weighted image
% % 'InversionRecoveryLookLocker' => T1 mapping
% % 'SingleSpinEcho' => T2 mapping
% % 'SingleSpinEchoWithFatSat' => Diffusion-weighted image
% % 'MultiEchoSpoiledGradientEcho' => Proton density fat fraction
% sigtype = 'SpoiledGradientEcho';
% 
% % Define sampling trajectory:
% % 'cartesian'
% % 'radial'
% % 'spiral'
% samptraj = 'radial';

% % Define 3D resolution and FOV
% fov = 420; % field-of-view (mm)
% mtx = 256; % matrix size
% npar = 24; % # of partitions
% slthick = 3; % slice thickness (mm)
% nset = 1; % # of sets

% % Spatial resolution
% fov = 500;        % mm
% mtx = 200;         % XY matrix size
% npar = 64;        % number of Cartesian Z partitions
% slthick = 3;      % mm
% nset = 1;         % # of sets

% % Define number of sampling lines
% np_cartesian = 256; % # of Cartesian lines
% np_radial = 288; % # of projections/spokes
% np_spiral = 48; % # of spiral arms
% sampmode = 'demo'; % sampling mode: 'demo', 'simple', 'eachEcho' 
% % Note that "sampmode" will affect the simulation time (mins to hours, depending on the number of Echoes).
% % Use 'eachEcho' option only when Echo-by-Echo simulation is nessasary

% % Radial acquisition
% np_radial = 128;  % number of golden-angle spokes
% np_cartesian = 96;
% np_spiral = 48;
% sampmode = 'demo'; % sampling mode: 'demo', 'simple', 'eachEcho' 

% % Define 3D respiratory motion curve and temporal resolution (eq. each TR or each volume)
% respmotion = 'respmov.mat';
% tempres = 400; % temporal resolution (ms)
% tempdur = 4000; % duration of each respiratory cycle (ms)
% SImov = 13; % largest superior-inferior (SI) excursion (mm)
% APmov = 6.5; % largest anterior-posterior (AP) excursion (mm)
% LRmov = 2; % largest left-right (LR) excursion (mm)

% No respiratory motion
respmotion = 'respmov.mat';
tempres = 400;
tempdur = 4000;
SImov = 0;
APmov = 0;
LRmov = 0;

% Define coil sensitivity map
coilmap = 'origcmap.mat';
% nc = 4; % # of coils
% 
% % Define fat-water chemical shift
% FWshift = 220; % water and fat are separated by approximately 440Hz in a 3T static field

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%% PART 1 %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
datapath = fileparts(mfilename('fullpath'));
cd(datapath)
addpath(genpath(datapath));

% Load defined tissue properties: T1, T2, ADC, PDFF
tissueprop = tissueproperty;

% % % respiratory motion pattern
% % load(respmotion); % respmov
% % tframe = floor(tempdur/tempres);
% % linv = genresp(respmov,tframe,[SImov APmov LRmov]);
% 
% % % Static phantom: no respiratory motion
% tframe = 1;
% % linv = ones(1,3);
% linv = genresp(respmov,tframe,[SImov APmov LRmov]);
% 
% % Convert mesh models to voxels (This step will take mins to hours, depending on the number of time frames)
% xpts = -round((fov/420)*mtx/2)+1:round((fov/420)*mtx/2);
% ypts = -round((fov/420)*mtx/2)+1:round((fov/420)*mtx/2); % x matrix size = y matrix size
% zpts = linspace(round(-npar*slthick/3+35),round(npar*slthick/3+35),npar);


% File name
saverootdir = '/Users/robertjones/Desktop/F26/MR-sim';
savedir = fullfile(saverootdir,'redo-coils-test');
if ~exist(savedir,'dir'), mkdir(savedir); end
savename = 'abdominal_static_GA_SOS';

% Sequence
sigtype = 'SpoiledGradientEchoWithFatSat'; %'SpoiledGradientEcho';

if strcmp(sigtype,'SpoiledGradientEchoWithFatSat')
    sigtag = 'spGEfs';
elseif strcmp(sigtype,'SpoiledGradientEcho')
    sigtag = 'spGE';
end


% Trajectory
% samptraj = 'radial';
samptraj = 'cartesian';

% Spatial dimensions
fov = 420;          % mm
mtx = 200;          % XY matrix size
npar = 64;           % Z partitions
slthick = 3;         % mm

% Sampling
np_radial = 256;
np_cartesian = mtx;
np_spiral = 48;
nset = 1;
sampmode = 'demo';

% Static phantom
tframe = 1;
linv = ones(1,3);

% Synthetic coil sensitivities
nc = 4;

% Fat-water chemical shift
FWshift = 220;

% Phantom voxel coordinates

% dx = fov/mtx;
% xpts = ((0:mtx-1) - (mtx-1)/2)*dx;
% ypts = ((0:mtx-1) - (mtx-1)/2)*dx;

% xpts = -mtx/2+1:mtx/2;
% ypts = -mtx/2+1:mtx/2;

% Phantom coordinate scaling
phantomFOV = 420;

% In-plane coordinates
dx_mesh = fov/phantomFOV;

xpts = ((0:mtx-1) - (mtx-1)/2)*dx_mesh;
ypts = ((0:mtx-1) - (mtx-1)/2)*dx_mesh;

assert(numel(xpts) == mtx);
assert(numel(ypts) == mtx);


zpts = linspace( ...
    round(-npar*slthick/3+35), ...
    round(npar*slthick/3+35), ...
    npar);


phanTag = sprintf('_FOV-%d_mtx-%d_npar-%d_zres-%d', ...
    fov,mtx,npar,slthick);
phanimgFile = [savedir filesep savename '_phanimg' phanTag '.mat'];
if exist(phanimgFile,'file')
    load(phanimgFile,'phanimg');
    fprintf('Phantom loaded\n');
else
    phanimg = mesh2model(tissueprop,linv,xpts,ypts,zpts);       
    save(phanimgFile,'phanimg','-v7.3')
    fprintf('Phantom generation done\n');
end

% % Show phantom images
% showimg(phanimg);title('Indexed phantom images: axial plane');
% fig00 = gcf;
% set(fig00,'Position',[267 135 769 736]);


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

forceUpdate = false;

outTag = sprintf('_FOV-%d_mtx-%d_npar-%d_zres-%d_nspoke-%d_seq-%s_traj-%s', ...
    fov,mtx,npar,slthick,np_radial,sigtag,samptraj);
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
    % Load in-vivo/simulated coil sensitivity maps
    % load(coilmap);
    % cmap = gencmap([mtx mtx npar],nc,origcmap);
    cmap = gencmap([mtx mtx npar],nc);
    
    % Sequence parameters
    [seqparam,defseq] = setseqparam(sigtype,[np npar nset],sampmode);
    
    defseq.demosig = defseq.demosig(end);
    
    
    % Bloch simulation
    sigevo = gensigevo(tissueprop,seqparam);

    set(gcf,'Position',[817 120 665 322]);
    set(gca,'FontSize',15);
    title(sprintf('Signal evolution - %s',sigtype));
    ylabel('Mxy'); xlabel('Excitation nb.');
    figname = [savedir filesep sprintf('sigevo_%s.png',outTag)];
    print(gcf,figname,'-dpng','-r300');



    
    % Convert voxels to phantom images (This step will take mins to hours, depending on the number of time frames)
    nt = length(defseq.demosig);
    [nr,~] = size(opts.kx);
    mixsamp = zeros(nr,np,nc,npar,nt,'single');
    nval = 0;
    for itp = 1:nt
        fprintf(' itp = %d\n',itp);
        fprintf(' - starting model2voximg...-\n');
        tic;
        imPall = model2voximg(phanimg(:,:,:,mod(defseq.demosig(itp)-1,tframe)+1),sigevo(defseq.demosig(itp),:,:)); % Ground truth images
    %     if itp == 1
    %         nval = calcnoiselvl(imPall,cmap);
    %     end    
        fprintf(' - done model2voximg! [%g s]\n',toc);
        tic;
        fprintf(' - starting voximg2ksp...-\n');
        mixsamp(:,:,:,:,itp) = voximg2ksp(imPall,cmap,nval,opts); % k-space + noise
        fprintf(' - done voximg2ksp! [%g s]\n',toc);
    end
    % save([savename '_mixsamp.mat'],'mixsamp','-v7.3')
    
    % Save parameters
    kx = opts.kx;
    ky = opts.ky;
    dcf = opts.wib;
    
    goldenRatio = (1 + sqrt(5))/2;
    goldenAngle = 180/goldenRatio;
    angles = mod((0:np-1)*goldenAngle,360);
    
    
    outTag = sprintf('_FOV-%d_mtx-%d_npar-%d_zres-%d_nspoke-%d_seq-%s_traj-%s', ...
        fov,mtx,npar,slthick,np_radial,sigtag,samptraj);
    sampFile = [savedir filesep savename '_mixsamp' outTag '.mat'];
    if ~exist(sampFile,'file')
        save(sampFile, ...
            'mixsamp','kx','ky','dcf','angles','cmap', ...
            'seqparam','defseq','opts','sigtype','samptraj', 'np_radial', ...
            'fov','mtx','npar','np','nc','-v7.3');
    end

    fprintf('Data acquisition done\n');
end

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%% PART 3 %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Convert 4D phantom k-space to images
reconimg = ksp2img(mixsamp,opts,cmap);
fprintf('Data reconstruction done\n');

% % Show phantom images
% showimg(reconimg(:,:,round(npar/2),:));colormap(gray);title('Reconstructed phantom images: axial plane')
% showimg(imrotate(squeeze(reconimg(round(mtx/2),:,:,:)),90));colormap(gray);title('Reconstructed phantom images: frontal plane')
% 
showimg(reconimg(:,:,:));colormap(gray);title('Reconstructed phantom images: axial plane');
set(gca,'FontSize',15);
colorbar;
set(gcf,'Position',[780 116 673 632]);
figname = [savedir filesep sprintf('reconimg-montage_%s.png',outTag)];
print(gcf,figname,'-dpng','-r300');


% showimg( flipud(permute(imrotate(reconimg(:,:,:),90),[3 1 2])) ); colormap(gray);title('Reconstructed phantom images: frontal plane')
% 
% disp('all done');

%% Save images

% phantom map - axial gif
gifname = [savedir filesep sprintf('phan-gif_%s_axial.gif',outTag)];
im_g = gif_image_garsos(gifname, abs(phanimg), 15, 0.2);


% recon image - axial gif
gifname = [savedir filesep sprintf('reconimg-gif_%s_axial.gif',outTag)];
im_g = gif_image_garsos(gifname, abs(reconimg), max(abs(reconimg(:))), 0.2);

% recon image - coronal gif
gifname = [savedir filesep sprintf('reconimg-gif_%s_cor.gif',outTag)];
im_g = gif_image_garsos(gifname, flipud(permute((reconimg(:,:,:)),[3 1 2])), max(abs(reconimg(:))), 0.2);



% GAR Angle
if strcmp(samptraj,'radial')
    fig0 = figure;
    plot(angles,'.-');
    xlabel('Spoke number');
    ylabel('Angle (degrees)');
    title('Golden-angle spoke ordering');
    set(gca,'FontSize',15);
    figname = [savedir filesep sprintf('gar-angle_%s.png',outTag)];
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
figname = [savedir filesep sprintf('traj_%s.png',outTag)];
print(fig1,figname,'-dpng','-r300');


% Coils
fig2 = figure;
for c = 1:nc
    subplot(2,2,c);
    imagesc(abs(cmap(:,:,c,round(npar/2))));
    axis image off;
    title(['Coil ' num2str(c)]);
    set(gca,'FontSize',15); colorbar;
%     clim([0 0.6]);
end
figname = [savedir filesep sprintf('coils_%s.png',outTag)];
print(fig2,figname,'-dpng','-r300');


% Show phantom images
showimg(phanimg);title('Indexed phantom images: axial plane');
fig00 = gcf;
set(fig00,'Position',[267 135 769 736]);
set(gca,'FontSize',15);
figname = [savedir filesep sprintf('coils_%s.png',outTag)];
print(fig00,figname,'-dpng','-r300');


close(fig00);

close(fig1);
close(fig2);

disp('done');


