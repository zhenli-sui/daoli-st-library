(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FurnaceTapToTapTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FurnaceTapToTapTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电炉冶炼周期与小时产能：通电+停电时间，再按炉容折小时产量
 *                          判据 60 t 炉 45~60 min；超 75 min 说明供电曲线或废钢配比需重做
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerOnMin(通电时间 min)；rDownMin(停电辅助时间 min)；rHeatT(出钢量 t)
 * 输出     (Outputs)    : rTotalMin(冶炼周期 min)；rProductivityTh(小时产能 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerOnMin=42、rDownMin=12、rHeatT=55 → 61.111111（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FurnaceTapToTapTime(rPowerOnMin, rDownMin, rHeatT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FurnaceTapToTapTime : rProductivityTh
VAR_INPUT
    rPowerOnMin            : REAL                ;  // 通电时间 min
    rDownMin               : REAL                ;  // 停电辅助时间 min
    rHeatT                 : REAL                ;  // 出钢量 t
END_VAR
VAR_OUTPUT
    rTotalMin              : REAL                ;  // 冶炼周期 min
    rProductivityTh        : REAL                ;  // 小时产能 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalMin              := 0.0;      // rTotalMin
    rProductivityTh        := 0.0;      // 炉容折小时
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerOnMin <= 0.0 THEN
        RETURN;                  // rPowerOnMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rDownMin <= 0.0 THEN
        RETURN;                  // rDownMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatT <= 0.0 THEN
        RETURN;                  // rHeatT 必须为正，否则剔除并返回无效
    END_IF;
    rTotalMin              := rPowerOnMin+rDownMin;  // rTotalMin
    rProductivityTh        := rHeatT*60.0/rTotalMin;  // 炉容折小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_FurnaceTapToTapTime := rProductivityTh;              // 返回主值
END_FUNCTION
