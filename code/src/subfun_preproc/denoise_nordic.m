function denoise_nordic(dataDir)

% By Lasse Knudsen https://github.com/LasseKnudsen1/NORDIC-VASO/blob/main/NORDIC_VASO_wrapper.m
% Edited by Marco Barilari 2024

% Wrapper to run NORDIC on VASO data (NIFTI_NORDIC.m) https://github.com/SteenMoeller/NORDIC_Raw.
% It runs NORDIC on nulled and not-nulled timeseries separately using magnitude-only, 
% and using appended noise-volume(s) (see link: ). 

% Path to directory containing noNORDIC nifti files. These files are here
% assumed to be named noNORDIC_runX_INV1_magn.nii or
% noNORDIC_runX_INV2_magn.nii (INV referring to nulled/notNulled). Naming can be changed in next section. 
% The folder containing input files is also output directory (can be changed with ARG.DIROUT below). 

% Set number of appended noise-volumes at the end of each timeseries 
% here it is 2 as we had 2 noise-volumes for each run and contrast (nulled
% or not-nulled). If you want thermal noise-level to be estimated by NORDIC
% instead, remove noise-volumes from input-timeseries and set this
% parameter to 0.
num_noiseVolumesLast = 2;

% Make ARG structure for NORDIC containing denoising parameters:
ARG.magnitude_only = 1; % only use magnitude images.
ARG.temporal_phase = 1;
ARG.phase_filter_width = 10;
ARG.gfactor_patch_overlap = 6;
ARG.save_gfactor_map = 1;
ARG.save_add_info = 1;
ARG.save_residual_matlab = 1;
ARG.factor_error = 1; % Threshold scaling (1 is default).
ARG.noise_volume_last = num_noiseVolumesLast;

% #### If you want to change patch-size:
% ARG.kernel_size_PCA=[28 28 1]; %patch size, defautl is [14 14 1]

% #### If you want to run NORDIC on complex-valued data :
% ARG.magnitude_only = 0; %Use both magnitude and phase 
% ARG.make_complex_nii=1; %Also output denoised phase timeseries

%% run NORDIC

nulled_list = dir(fullfile(dataDir, '*_nulled*'));

notnulled_list = dir(fullfile(dataDir, '*_notnulled*'));

ARG.DIROUT = [dataDir '/'];

for run = 1:size(nulled_list, 1)
    % Note, even if ARG.magnitude_only=1 we still need to provide path to
    % both magnitude images (1st argument) and phase images (2nd argument).
    % NORDIC will just ignore the second argument.

    input_nulled_mag = fullfile(dataDir, ...
                        nulled_list(run).name);

    input_nulled_phase = fullfile(dataDir, ...
                        nulled_list(run).name);

    input_notnulled_mag = fullfile(dataDir, ...
                        notnulled_list(run).name);

    input_notnulled_phase = fullfile(dataDir, ...
                        notnulled_list(run).name);
    
    fprintf('\n DENOISING IMAGE : %s\n', nulled_list(run).name)

    % nulled
    NIFTI_NORDIC(input_nulled_mag, ...
                input_nulled_phase, ...
                [nulled_list(run).name(1:length(nulled_list(run).name)-10) 'label-nordicDenoised_nulled'], ...
                ARG);

    fprintf('\n DENOISING IMAGE : %s\n', notnulled_list(run).name)
    
    % not-nulled
    NIFTI_NORDIC(input_notnulled_mag, ...
                input_notnulled_phase, ...
                [notnulled_list(run).name(1:length(notnulled_list(run).name)-13) 'label-nordicDenoised_notnulled'], ...
                ARG);

end

% gzip the output files
gzip(fullfile(dataDir, '*.nii'));
gzip(fullfile(dataDir, '*.mat'));

% Delete the original files after compression
delete(fullfile(dataDir, '*.nii'));
delete(fullfile(dataDir, '*.mat'));