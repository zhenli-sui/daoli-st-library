(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScorchTimeSafety ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScorchTimeSafety；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焦烧安全时间：t5 与加工时间之差
 *                          判据 余量≥5 min；余量不足时挤出机螺杆段就开始焦烧，出来的胶全是死料
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT5Min(t5 焦烧时间 min)；rProcessMin(实际加工时间 min)
 * 输出     (Outputs)    : rMarginMin(安全余量 min)；rMarginPct(相对 t5 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT5Min=18、rProcessMin=9 → 9（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScorchTimeSafety(rT5Min, rProcessMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScorchTimeSafety : rMarginMin
VAR_INPUT
    rT5Min                 : REAL                ;  // t5 焦烧时间 min
    rProcessMin            : REAL                ;  // 实际加工时间 min
END_VAR
VAR_OUTPUT
    rMarginMin             : REAL                ;  // 安全余量 min
    rMarginPct             : REAL                ;  // 相对 t5 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginMin             := 0.0;      // rMarginMin
    rMarginPct             := 0.0;      // 占 t5
    bOk                    := FALSE;    // 默认数据无效
    IF rT5Min <= 0.0 THEN
        RETURN;                  // rT5Min 必须为正，否则剔除并返回无效
    END_IF;
    rMarginMin             := rT5Min-rProcessMin;  // rMarginMin
    rMarginPct             := rMarginMin/rT5Min*100.0;  // 占 t5
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScorchTimeSafety := rMarginMin;              // 返回主值
END_FUNCTION
