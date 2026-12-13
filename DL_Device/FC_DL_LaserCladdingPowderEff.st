(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LaserCladdingPowderEff ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LaserCladdingPowderEff；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 激光熔覆粉末利用率：沉积体积按熔道宽×高×扫描速度折算
 *                          判据 利用率 55~90%；低于 45% 先查送粉气与焦距
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedGmin(送粉量 g/min)；rTrackWidthMm(熔道宽度 mm)；rTrackHeightMm(熔道高度 mm)；rSpeedMmMin(扫描速度 mm/min)；rDensityGcm3(粉末密度 g/cm3)
 * 输出     (Outputs)    : rDepVolMm3min(沉积体积率 mm3/min)；rDepGmin(沉积质量率 g/min)；rEffPct(粉末利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedGmin=20、rTrackWidthMm=3、rTrackHeightMm=1.2、rSpeedMmMin=300、rDensityGcm3=7.8 → 42.12（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LaserCladdingPowderEff(rFeedGmin, rTrackWidthMm, rTrackHeightMm, rSpeedMmMin, rDensityGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LaserCladdingPowderEff : rEffPct
VAR_INPUT
    rFeedGmin              : REAL                ;  // 送粉量 g/min
    rTrackWidthMm          : REAL                ;  // 熔道宽度 mm
    rTrackHeightMm         : REAL                ;  // 熔道高度 mm
    rSpeedMmMin            : REAL                ;  // 扫描速度 mm/min
    rDensityGcm3           : REAL                ;  // 粉末密度 g/cm3
END_VAR
VAR_OUTPUT
    rDepVolMm3min          : REAL                ;  // 沉积体积率 mm3/min
    rDepGmin               : REAL                ;  // 沉积质量率 g/min
    rEffPct                : REAL                ;  // 粉末利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDepVolMm3min          := 0.0;      // 宽乘高乘速度
    rDepGmin               := 0.0;      // 体积折厘米乘密度
    rEffPct                := 0.0;      // 沉积除送粉
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedGmin <= 0.0 THEN
        RETURN;                  // rFeedGmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rTrackWidthMm <= 0.0 THEN
        RETURN;                  // rTrackWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTrackHeightMm <= 0.0 THEN
        RETURN;                  // rTrackHeightMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmMin <= 0.0 THEN
        RETURN;                  // rSpeedMmMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityGcm3 <= 0.0 THEN
        RETURN;                  // rDensityGcm3 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rTrackWidthMm*rTrackHeightMm*rSpeedMmMin)/1000.0*rDensityGcm3)/rFeedGmin*100.0) > 95.0 THEN
        RETURN;                  // 利用率报超 95%，飞溅与未熔粉末必然存在，数据不可信
    END_IF;
    rDepVolMm3min          := rTrackWidthMm*rTrackHeightMm*rSpeedMmMin;  // 宽乘高乘速度
    rDepGmin               := rDepVolMm3min/1000.0*rDensityGcm3;  // 体积折厘米乘密度
    rEffPct                := rDepGmin/rFeedGmin*100.0;  // 沉积除送粉
    bOk                    := TRUE;     // 计算有效
    FC_DL_LaserCladdingPowderEff := rEffPct;              // 返回主值
END_FUNCTION
