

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
% samptraj = 'radial';
samptraj = 'cartesian';

% Spatial dimensions
fov = 420;          % mm
mtx = 128;          % XY matrix size
npar = 64;           % Z partitions
slthick = 3;         % mm

% Sampling
np_radial = 128;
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

tframe = floor(tempdur/tempres);
linv = genresp(respmov,tframe,[SImov APmov LRmov]);

fprintf('Number of respiratory frames: %d\n',tframe);


% Synthetic coil sensitivities
nc = 12;

% Fat-water chemical shift
FWshift = 220;


% Phantom coordinate scaling
phantomFOV = 420;

% In-plane coordinates
dx_mesh = fov/phantomFOV;

xmax = (fov/420)*mtx/2;

xpts = linspace(-xmax, xmax, mtx);
ypts = linspace(-xmax, xmax, mtx);

% xpts = ((0:mtx-1) - (mtx-1)/2)*dx_mesh;
% ypts = ((0:mtx-1) - (mtx-1)/2)*dx_mesh;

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
    figname = [savedir filesep sprintf('sigevo_%s_resp.png',outTag)];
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



% recon image - axial gif
gifname = [savedir filesep sprintf('reconimg-gif_%s_axial_resp.gif',outTag)];
im_g = gif_image_garsos(gifname, abs(reconimg), max(abs(reconimg(:))), 0.2);

% recon image - coronal gif
gifname = [savedir filesep sprintf('reconimg-gif_%s_cor_resp.gif',outTag)];
im_g = gif_image_garsos(gifname, flipud(permute((reconimg(:,:,:)),[3 1 2])), max(abs(reconimg(:))), 0.2);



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
fig2 = figure;
for c = 1:nc
    subplot(2,2,c);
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
    k0 = complex(zeros(np,nc,npar,'like',mixsamp));
    
    for ispoke = 1:np
        k0(ispoke,:,:) = reshape( ...
            mixsamp(k0idx(ispoke),ispoke,:,:,1), ...
            [1 nc npar]);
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









