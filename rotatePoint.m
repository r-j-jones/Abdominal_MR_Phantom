function q = rotatePoint(p, ang)
%ROTATEPOINT Rotate a 2D or 3D point about the Z axis.
%
%   q = rotatePoint(p, ang)
%
%   p   : [x y] or [x y z] coordinate
%   ang : rotation angle in degrees
%   q   : rotated coordinate, same dimensions as p
%
% RJ  |  11-18-2026

    if ~isnumeric(p) || ~isreal(p) || ...
            ~isvector(p) || ~ismember(numel(p), [2 3])
        error('p must be a 2D or 3D coordinate.');
    end

    wasColumn = iscolumn(p);
    p = p(:);

    R = [cosd(ang), -sind(ang);
         sind(ang),  cosd(ang)];

    if numel(p) == 2
        q = R * p;
    else
        q = [R * p(1:2); p(3)];
    end

    if ~wasColumn
        q = q.';
    end
end
