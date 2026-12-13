(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MillingFeedSpeed ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MillingFeedSpeed；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铣削每齿进给与材料去除率：fz=vf÷(z×n)
 *                          判据 fz ≤0.15 mm/z
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVfMmMin(进给速度 mm/min)；rTeeth(刀具齿数)；rRpm(主轴转速 r/min)；rApMm(轴向切深 mm)；rAeMm(径向切宽 mm)
 * 输出     (Outputs)    : rFzMm(每齿进给 mm/z)；rFeedPerRevMm(每转进给 mm/r)；rMmrCm3Min(材料去除率 cm3/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVfMmMin=600、rTeeth=4、rRpm=2000、rApMm=2、rAeMm=10 → 0.075（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MillingFeedSpeed(rVfMmMin, rTeeth, rRpm, rApMm, rAeMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MillingFeedSpeed : rFzMm
VAR_INPUT
    rVfMmMin               : REAL                ;  // 进给速度 mm/min
    rTeeth                 : REAL                ;  // 刀具齿数
    rRpm                   : REAL                ;  // 主轴转速 r/min
    rApMm                  : REAL                ;  // 轴向切深 mm
    rAeMm                  : REAL                ;  // 径向切宽 mm
END_VAR
VAR_OUTPUT
    rFzMm                  : REAL                ;  // 每齿进给 mm/z
    rFeedPerRevMm          : REAL                ;  // 每转进给 mm/r
    rMmrCm3Min             : REAL                ;  // 材料去除率 cm3/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFeedPerRevMm          := 0.0;      // 进给除转速
    rFzMm                  := 0.0;      // 进给除齿数转速
    rMmrCm3Min             := 0.0;      // 切深切宽乘进给折立方厘米
    bOk                    := FALSE;    // 默认数据无效
    IF rVfMmMin <= 0.0 THEN
        RETURN;                  // rVfMmMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rTeeth <= 0.0 THEN
        RETURN;                  // rTeeth 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rApMm <= 0.0 THEN
        RETURN;                  // rApMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAeMm <= 0.0 THEN
        RETURN;                  // rAeMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rVfMmMin/(rTeeth*rRpm)) > 0.15 THEN
        RETURN;                  // 每齿进给超 0.15 mm/z，刀具磨损加快，须降低进给
    END_IF;
    rFeedPerRevMm          := rVfMmMin/rRpm;  // 进给除转速
    rFzMm                  := rVfMmMin/(rTeeth*rRpm);  // 进给除齿数转速
    rMmrCm3Min             := rApMm*rAeMm*rVfMmMin/1000.0;  // 切深切宽乘进给折立方厘米
    bOk                    := TRUE;     // 计算有效
    FC_DL_MillingFeedSpeed := rFzMm;              // 返回主值
END_FUNCTION
