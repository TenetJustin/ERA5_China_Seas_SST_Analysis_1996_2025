clear; clc; close all;

ncfile = 'your_path\era5_1996_2025_sst.nc';

outdir = 'your_path\ERA5_SST_Figures';
if ~exist(outdir, 'dir')
    mkdir(outdir);
end

fprintf('正在读取 ERA5 SST 数据...\n');

lon  = ncread(ncfile, 'longitude');
lat  = ncread(ncfile, 'latitude');
time = ncread(ncfile, 'valid_time');

% 时间转换
time_dt = datetime(double(time), ...
    'ConvertFrom', 'posixtime', ...
    'TimeZone', 'UTC');

% 去掉时区，方便后续处理
time_dt.TimeZone = '';

years_all  = year(time_dt);
months_all = month(time_dt);

year_start = min(years_all);
year_end   = max(years_all);
years = year_start:year_end;
nyear = length(years);

fprintf('数据时间范围：%d-%d\n', year_start, year_end);
fprintf('经度范围：%.2f°E - %.2f°E\n', min(lon), max(lon));
fprintf('纬度范围：%.2f°N - %.2f°N\n', min(lat), max(lat));

% sst: longitude × latitude × time
sst = ncread(ncfile, 'sst');
sst = single(sst) - 273.15;     % K 转 ℃

% 去除异常值
sst(sst < -5 | sst > 40) = NaN;

[nlon, nlat, ntime] = size(sst);
fprintf('SST 数据维度：%d × %d × %d\n', nlon, nlat, ntime);

% 纬度加权，避免高纬格点面积偏差
weights_lat = cosd(lat(:));
W = repmat(weights_lat', nlon, 1);   % nlon × nlat

%%===============================================================
fprintf('正在计算多年平均 SST...\n');

sst_mean = mean(sst, 3, 'omitnan');

fig = figure('Color', 'w', 'Position', [100 100 900 650]);
plot_sst_map(lon, lat, sst_mean, ...
    'Mean SST over China Seas, 1996-2025', ...
    'SST (°C)', [0 32]);

exportgraphics(fig, fullfile(outdir, 'Fig01_mean_sst_1996_2025.png'), ...
    'Resolution', 300);

%%===============================================================
fprintf('正在计算四季 SST...\n');

season_name = {'Winter DJF', 'Spring MAM', 'Summer JJA', 'Autumn SON'};
season_months = {
    [12 1 2], ...
    [3 4 5], ...
    [6 7 8], ...
    [9 10 11]
};

sst_season = nan(nlon, nlat, 4, 'single');

for s = 1:4
    idx = ismember(months_all, season_months{s});
    sst_season(:,:,s) = mean(sst(:,:,idx), 3, 'omitnan');
end

fig = figure('Color', 'w', 'Position', [100 80 1200 900]);
tiledlayout(2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

for s = 1:4
    nexttile;
    plot_sst_map_simple(lon, lat, sst_season(:,:,s), ...
        season_name{s}, [0 32]);
end

cb = colorbar;
cb.Layout.Tile = 'east';
cb.Label.String = 'SST (°C)';
cb.FontSize = 12;

sgtitle('Seasonal Mean SST over China Seas, 1996-2025', ...
    'FontSize', 18, 'FontWeight', 'bold');

exportgraphics(fig, fullfile(outdir, 'Fig02_seasonal_sst_1996_2025.png'), ...
    'Resolution', 300);

%%===============================================================
fprintf('正在计算区域平均 SST 时间序列...\n');

regional_daily = nan(ntime, 1);

for t = 1:ntime
    temp = sst(:,:,t);
    valid = ~isnan(temp);
    regional_daily(t) = sum(double(temp(valid)) .* double(W(valid)), 'omitnan') ...
                      / sum(double(W(valid)), 'omitnan');
end

%%===============================================================
fprintf('正在计算月平均 SST 和 SST 距平...\n');

month_time = dateshift(time_dt, 'start', 'month');
month_list = unique(month_time);
nmonth = length(month_list);

regional_monthly = nan(nmonth, 1);

for i = 1:nmonth
    idx = month_time == month_list(i);
    regional_monthly(i) = mean(regional_daily(idx), 'omitnan');
end

month_num = month(month_list);

monthly_clim = nan(12, 1);

for m = 1:12
    idx = month_num == m;
    monthly_clim(m) = mean(regional_monthly(idx), 'omitnan');
end

% 月距平
regional_monthly_anom = nan(nmonth, 1);

for i = 1:nmonth
    m = month_num(i);
    regional_monthly_anom(i) = regional_monthly(i) - monthly_clim(m);
end

fig = figure('Color', 'w', 'Position', [100 100 1100 450]);

plot(month_list, regional_monthly_anom, 'LineWidth', 1.2);
hold on;
yline(0, 'k--', 'LineWidth', 1);

grid on;
box on;

xlabel('Year', 'FontSize', 13);
ylabel('SST anomaly (°C)', 'FontSize', 13);
title('Monthly Regional Mean SST Anomaly over China Seas, 1996-2025', ...
    'FontSize', 15, 'FontWeight', 'bold');

set(gca, 'FontSize', 12, 'LineWidth', 1);

exportgraphics(fig, fullfile(outdir, 'Fig03_monthly_sst_anomaly_1996_2025.png'), ...
    'Resolution', 300);

%%===============================================================
fprintf('正在计算年平均区域 SST 趋势...\n');

regional_annual = nan(nyear, 1);

for i = 1:nyear
    yy = years(i);
    idx = years_all == yy;
    regional_annual(i) = mean(regional_daily(idx), 'omitnan');
end

p = polyfit(years(:), regional_annual(:), 1);
trend_line = polyval(p, years);
trend_decade = p(1) * 10;

[r_regional, p_regional] = corr(years(:), regional_annual(:), ...
    'Rows', 'complete');

fig = figure('Color', 'w', 'Position', [100 100 900 500]);

plot(years, regional_annual, 'o-', ...
    'LineWidth', 1.5, ...
    'MarkerSize', 5);
hold on;

plot(years, trend_line, 'r-', 'LineWidth', 2.2);

grid on;
box on;

xlabel('Year', 'FontSize', 13);
ylabel('Annual mean SST (°C)', 'FontSize', 13);

title('Annual Mean SST Trend over China Seas, 1996-2025', ...
    'FontSize', 15, 'FontWeight', 'bold');

txt = sprintf('Trend = %.3f °C/decade,  p = %.3f', trend_decade, p_regional);
text(years(2), max(regional_annual)-0.1, txt, ...
    'FontSize', 12, ...
    'BackgroundColor', 'w', ...
    'EdgeColor', [0.7 0.7 0.7]);

set(gca, 'FontSize', 12, 'LineWidth', 1);

exportgraphics(fig, fullfile(outdir, 'Fig04_annual_sst_trend_1996_2025.png'), ...
    'Resolution', 300);

fprintf('区域平均 SST 趋势 = %.4f ℃/10年\n', trend_decade);
fprintf('显著性 p = %.4f\n', p_regional);

%%===============================================================
fprintf('正在计算每个格点的年平均 SST...\n');

sst_annual_grid = nan(nlon, nlat, nyear, 'single');

for i = 1:nyear
    yy = years(i);
    idx = years_all == yy;
    sst_annual_grid(:,:,i) = mean(sst(:,:,idx), 3, 'omitnan');
end

%%===============================================================
fprintf('正在计算空间趋势图...\n');

trend_map = nan(nlon, nlat);
p_map = nan(nlon, nlat);

x = years(:);
x_center = x - mean(x);

for i = 1:nlon
    for j = 1:nlat

        y = squeeze(double(sst_annual_grid(i,j,:)));

        valid = ~isnan(y);

        if sum(valid) >= 20
            xv = x(valid);
            yv = y(valid);

            pp = polyfit(xv, yv, 1);
            trend_map(i,j) = pp(1) * 10;   % ℃/10年

            % 显著性检验
            [~, pval] = corr(xv(:), yv(:), 'Rows', 'complete');
            p_map(i,j) = pval;
        end
    end
end

%%===============================================================
fig = figure('Color', 'w', 'Position', [100 100 900 650]);

plot_sst_map(lon, lat, trend_map, ...
    'Spatial Trend of SST over China Seas, 1996-2025', ...
    'Trend (°C/decade)', [-0.2 0.8]);

hold on;

% 添加显著性点 p < 0.05
[Lon2, Lat2] = meshgrid(lon, lat);
sig = p_map' < 0.05;

% 为避免点太密，稀疏显示
step = 4;
Lon_sig = Lon2(1:step:end, 1:step:end);
Lat_sig = Lat2(1:step:end, 1:step:end);
sig_sub = sig(1:step:end, 1:step:end);

plot(Lon_sig(sig_sub), Lat_sig(sig_sub), ...
    'k.', 'MarkerSize', 4);

text(min(lon)+1, min(lat)+2, ...
    'Black dots: p < 0.05', ...
    'FontSize', 11, ...
    'BackgroundColor', 'w', ...
    'EdgeColor', [0.7 0.7 0.7]);

exportgraphics(fig, fullfile(outdir, 'Fig05_spatial_sst_trend_1996_2025.png'), ...
    'Resolution', 300);

save(fullfile(outdir, 'era5_sst_analysis_results.mat'), ...
    'lon', 'lat', 'time_dt', ...
    'sst_mean', 'sst_season', ...
    'regional_daily', 'regional_monthly', ...
    'regional_monthly_anom', ...
    'regional_annual', ...
    'trend_map', 'p_map', ...
    'years', 'trend_decade', 'p_regional', ...
    '-v7.3');

fprintf('全部计算完成！结果已保存到：\n%s\n', outdir);

%%===============================================================
%%===============================================================
function plot_sst_map(lon, lat, field, ttl, cb_label, clim_range)

    [lat_plot, idx_lat] = sort(lat, 'ascend');
    field_plot = field(:, idx_lat);

    imagesc(lon, lat_plot, field_plot');
    set(gca, 'YDir', 'normal');

    axis equal tight;
    xlim([min(lon) max(lon)]);
    ylim([min(lat) max(lat)]);

    colormap(turbo);
    caxis(clim_range);

    cb = colorbar;
    cb.Label.String = cb_label;
    cb.FontSize = 12;

    hold on;

    load coastlines;
    geoshow(coastlat, coastlon, ...
        'DisplayType', 'polygon', ...
        'FaceColor', [0.75 0.88 0.70], ...
        'EdgeColor', 'k', ...
        'LineWidth', 0.6);

    xlabel('Longitude (°E)', 'FontSize', 13);
    ylabel('Latitude (°N)', 'FontSize', 13);

    title(ttl, 'FontSize', 15, 'FontWeight', 'bold');

    set(gca, ...
        'FontSize', 12, ...
        'LineWidth', 1, ...
        'TickDir', 'out', ...
        'Box', 'on', ...
        'Layer', 'top');

end

function plot_sst_map_simple(lon, lat, field, ttl, clim_range)

    [lat_plot, idx_lat] = sort(lat, 'ascend');
    field_plot = field(:, idx_lat);

    imagesc(lon, lat_plot, field_plot');
    set(gca, 'YDir', 'normal');

    axis equal tight;
    xlim([min(lon) max(lon)]);
    ylim([min(lat) max(lat)]);

    colormap(turbo);
    caxis(clim_range);

    hold on;

    load coastlines;

    geoshow(coastlat, coastlon, ...
        'DisplayType', 'polygon', ...
        'FaceColor', [0.75 0.88 0.70], ...
        'EdgeColor', 'k', ...
        'LineWidth', 0.6);

    title(ttl, 'FontSize', 13, 'FontWeight', 'bold');

    xlabel('Longitude (°E)', 'FontSize', 11);
    ylabel('Latitude (°N)', 'FontSize', 11);

    set(gca, ...
        'FontSize', 11, ...
        'LineWidth', 1, ...
        'TickDir', 'out', ...
        'Box', 'on', ...
        'Layer', 'top');

end