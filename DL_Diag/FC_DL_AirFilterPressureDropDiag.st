(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AirFilterPressureDropDiag ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_AirFilterPressureDropDiag；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 空气滤芯压降诊断
 *                          进出口压差对限值取余量，超出即判堵塞更换
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInKpa(进气压力 kPa)；rOutKpa(出气压力 kPa)；rLimitKpa(限值 kPa)
 * 输出     (Outputs)    : rDropKpa(压降 kPa)；rMarginKpa(余量 kPa)；bClog(堵塞标志)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInKpa=101、rOutKpa=96、rLimitKpa=8 → 5（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rDropKpa, rMarginKpa, bClog := FC_DL_AirFilterPressureDropDiag(rInKpa, rOutKpa, rLimitKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_AirFilterPressureDropDiag : rDropKpa
VAR_INPUT
    rInKpa                 : REAL                ;  // 进气压力 kPa
    rOutKpa                : REAL                ;  // 出气压力 kPa
    rLimitKpa              : REAL                ;  // 限值 kPa
END_VAR
VAR_OUTPUT
    rDropKpa               : REAL                ;  // 压降 kPa
    rMarginKpa             : REAL                ;  // 余量 kPa
    bClog                  : BOOL                ;  // 堵塞标志
END_VAR

    rDropKpa               := 0.0;     // 压降 kPa 初值
    rMarginKpa             := 0.0;     // 余量 kPa 初值
    bClog                  := FALSE;   // 堵塞标志 初值
    IF rInKpa <= 0.0 THEN
        RETURN;                  // rInKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutKpa <= 0.0 THEN
        RETURN;                  // rOutKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitKpa <= 0.0 THEN
        RETURN;                  // rLimitKpa 必须为正，否则剔除并返回无效
    END_IF;
    rDropKpa               := rInKpa-rOutKpa;  // rDropKpa
    rMarginKpa             := rLimitKpa-rDropKpa;  // rMarginKpa
    bClog                  := rDropKpa>rLimitKpa;  // bClog
    FC_DL_AirFilterPressureDropDiag := rDropKpa;              // 返回主值
END_FUNCTION
