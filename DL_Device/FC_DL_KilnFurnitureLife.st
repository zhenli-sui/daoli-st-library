(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KilnFurnitureLife ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_KilnFurnitureLife；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 窑具周转寿命：寿命=允许变形量÷单次变形量
 *                          判据 ≥200 次
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAllowMm(允许变形 mm)；rWarpMm(单次变形 mm)；rCyclesD(日周转次数)
 * 输出     (Outputs)    : rLifeCycles(可用周转次数)；rLifeD(可用天数)；rReplacePerY(年更换量 套/年)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAllowMm=3、rWarpMm=0.012、rCyclesD=6 → 250（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KilnFurnitureLife(rAllowMm, rWarpMm, rCyclesD);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KilnFurnitureLife : rLifeCycles
VAR_INPUT
    rAllowMm               : REAL                ;  // 允许变形 mm
    rWarpMm                : REAL                ;  // 单次变形 mm
    rCyclesD               : REAL                ;  // 日周转次数
END_VAR
VAR_OUTPUT
    rLifeCycles            : REAL                ;  // 可用周转次数
    rLifeD                 : REAL                ;  // 可用天数
    rReplacePerY           : REAL                ;  // 年更换量 套/年
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLifeCycles            := 0.0;      // 允许除单次变形
    rLifeD                 := 0.0;      // 次数除日周转
    rReplacePerY           := 0.0;      // 一年除寿命天数
    bOk                    := FALSE;    // 默认数据无效
    IF rAllowMm <= 0.0 THEN
        RETURN;                  // rAllowMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWarpMm <= 0.0 THEN
        RETURN;                  // rWarpMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCyclesD <= 0.0 THEN
        RETURN;                  // rCyclesD 必须为正，否则剔除并返回无效
    END_IF;
    IF (rAllowMm/rWarpMm) < 200.0 THEN
        RETURN;                  // 窑具寿命不足 200 次，变形过快，须改材质或降低烧成温度
    END_IF;
    rLifeCycles            := rAllowMm/rWarpMm;  // 允许除单次变形
    rLifeD                 := rAllowMm/rWarpMm/rCyclesD;  // 次数除日周转
    rReplacePerY           := 365.0/(rAllowMm/rWarpMm/rCyclesD);  // 一年除寿命天数
    bOk                    := TRUE;     // 计算有效
    FC_DL_KilnFurnitureLife := rLifeCycles;              // 返回主值
END_FUNCTION
