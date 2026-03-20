function reorient_mask_to_session_space(subID, root_dir)


    raw_layer_dir = fullfile(root_dir, 'inputs', 'blam_anat_lfmri-layers');
    raw_anat_preproc_dir = fullfile(root_dir, 'inputs', 'blam_anat_bidspm-preproc');

    derivatives_dir = fullfile(root_dir, 'outputs', 'derivatives');
    layerfMRI_dir = fullfile(derivatives_dir, 'lfmri-roi');

    logfile_dir = fullfile(derivatives_dir, 'logfile');

    % the subject we want to analyse;
    % subID = {'SC04'}; % SC08 SC09 SC12 SC13 SC14 EB05 EB07 EB08 EB10
    % session_label = '01'; 

    % subID = {'SC04'}; % SC04
    % session_label = '02'; 

    % subID = {'SC10'}; % EB06 SC10
    % session_label = '03'; 

    %% Reorient layers and roi masks to main task space

    % Ensure the destination directory exists
    destinationDir = fullfile(layerfMRI_dir, ['sub-' subID], 'roi');

    if ~exist(destinationDir, 'dir')
        mkdir(destinationDir)
    end

    if ~exist(fullfile(logfile_dir, ['sub-' subID]), 'dir')
        mkdir(fullfile(logfile_dir, ['sub-' subID]))
    end

       
    % Load roi mask(s)
    mask_struct = dir(fullfile(destinationDir, '*mask.nii'));

    % Some of the masks could be oriented to ses-01, ses-02 (no need to be re-oriented, and ses-03.
    
    %% First, reorient all the rois in ses-03 to ses-01
    
    % Filter files to only include those that contain 'space-individualSes01_' and end with 'mask.nii'
    mask_struct = mask_struct(contains({mask_struct.name}, 'space-individualSes03_'));

    if ~isempty(mask_struct)

        imagesToReorient = [];
        
        for i = 1:size(mask_struct, 1)
            
            imagesToReorient{end+1, 1} = fullfile(destinationDir, ...
                mask_struct(i).name);
            
        end

        fprintf('Reorient these masks from ses-03 to ses-01 space: \n')
        fprintf('(assuming that rim012 needs only to be reoriented from ses-01 to ses-02 \n\n')
        disp(imagesToReorient)

        load(fullfile(raw_anat_preproc_dir, ...
                    ['sub-' subID], ...
                    ['ses-03'], ...
                    'anat', ...
                    ['CoregistrationFromses-03ToSes-01_xfm.mat']));

        matlabbatch{1}.spm.util.reorient.srcfiles = imagesToReorient;
        matlabbatch{1}.spm.util.reorient.transform.transM = inv(transformationMatrix);
        matlabbatch{1}.spm.util.reorient.prefix = 'backToSes01_';

        jobname = fullfile(logfile_dir, ...
            ['sub-' subID], ...
            'reorient_rois_ses03Toses01.mat');
        
        save(jobname, 'matlabbatch')
        
        spm_jobman('run', matlabbatch);

        % Define the directory and the prefix to search for
        prefix = 'backToSes01_';
        oldString = 'space-individualSes03_';
        newString = 'space-individualSes01_';

        % Get a list of all files in the directory
        files = dir(fullfile(destinationDir, [prefix '*']));

        % Loop through each file and rename it
        for i = 1:length(files)
            oldName = files(i).name;
            newName = strrep(oldName, oldString, newString);
            newName = strrep(newName, prefix, '');
            
            % Construct full file paths
            oldFilePath = fullfile(files(i).folder, oldName);
            newFilePath = fullfile(files(i).folder, newName);
            
            fprintf('Renaming file: %s \nto %s\n', oldFilePath, newFilePath);

            % Rename the file
            movefile(oldFilePath, newFilePath);
        end
    
    end

    % copy layers (rim012) to derivatives
    rim012 = fullfile(raw_layer_dir, ...
        ['sub-' subID], ...
        'rim012.nii.gz');

    % Move the file and change its name
    newFileName = ['sub-' subID '_space-individualSes01_desc-rim012_dseg.nii.gz'];

    command = sprintf('cp -L %s %s', rim012, fullfile(destinationDir, newFileName));

    system(command);

    rim012 = fullfile(destinationDir, newFileName);

    rim012 = gunzip(rim012);

    delete([rim012{1} '.gz'])

    % Get the masks to reorient
    all_mask_files = dir(fullfile(destinationDir, '*mask.nii'));

    % Filter files to only include those that contain 'space-individualSes01_' and end with 'mask.nii'
    mask_struct = all_mask_files(contains({all_mask_files.name}, 'space-individualSes01_'));

    imagesToReorient = [];

    imagesToReorient = rim012;

    for i = 1:size(mask_struct, 1)
        
        imagesToReorient{end+1, 1} = fullfile(destinationDir, ... 
                                            mask_struct(i).name);
        
    end

    load(fullfile(raw_anat_preproc_dir, ...
                ['sub-' subID], ...
                ['ses-02'], ...
                'anat', ...
                ['CoregistrationFromses-02ToSes-01_xfm.mat']));


    fprintf('Reorient these masks from ses-01 to ses-02 space: \n')
    disp(imagesToReorient)

    matlabbatch{1}.spm.util.reorient.srcfiles = imagesToReorient;
    matlabbatch{1}.spm.util.reorient.transform.transM = transformationMatrix;
    matlabbatch{1}.spm.util.reorient.prefix = 'backToSes02_';

    jobname = fullfile(logfile_dir, ...
                    ['sub-' subID], ...
                    'reorient_rim012_and_rois.mat'); 

    save(jobname, 'matlabbatch')

    spm_jobman('run', matlabbatch);

    % Define the directory and the prefix to search for
    prefix = 'backToSes02_';
    oldString = 'space-individualSes01_';
    newString = 'space-individualSes02_';

    % Get a list of all files in the directory
    files = dir(fullfile(destinationDir, [prefix '*']));

    % Loop through each file and rename it
    for i = 1:length(files)
        oldName = files(i).name;
        newName = strrep(oldName, oldString, newString);
        newName = strrep(newName, prefix, '');
        
        % Construct full file paths
        oldFilePath = fullfile(files(i).folder, oldName);
        newFilePath = fullfile(files(i).folder, newName);
        
        fprintf('Renaming file: %s \nto %s\n', oldFilePath, newFilePath);

        % Rename the file
        movefile(oldFilePath, newFilePath);
    end

    % Get a list of all .nii files in the destination directory
    nii_files = dir(fullfile(destinationDir, '*.nii'));

    % Loop through each file and gzip it
    for i = 1:length(nii_files)
        nii_file = fullfile(nii_files(i).folder, nii_files(i).name);
        fprintf('Compressing file: %s\n', nii_file);
        gzip(nii_file);
        delete(nii_file); % Optionally delete the original .nii file after compression
    end

    fprintf('Reorientation completed.\n');