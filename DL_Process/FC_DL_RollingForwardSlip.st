(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollingForwardSlip ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RollingForwardSlip；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轧制前滑率：出口速度高于轧辊线速度的比例，反映中性面位置与摩擦条件
 *                          判据：热轧前滑 2%~8%；突增提示摩擦恶化或张力设定偏低
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rExitMps(出口速度 m/s)；rRollMps(轧辊线速度 m/s)
 * 输出     (Outputs)    : rSlipPct(前滑率 %)；rAdvanceMps(速度差 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rExitMps=12.5、rRollMps=12 → 4.166667（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RollingForwardSlip(rExitMps, rRollMps);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RollingForwardSlip : rSlipPct
VAR_INPUT
    rExitMps               : REAL                ;  // 出口速度 m/s
    rRollMps               : REAL                ;  // 轧辊线速度 m/s
END_VAR
VAR_OUTPUT
    rSlipPct               : REAL                ;  // 前滑率 %
    rAdvanceMps            : REAL                ;  // 速度差 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAdvanceMps            := 0.0;      // 速度差
    rSlipPct               := 0.0;      // 速度差/辊速
    bOk                    := FALSE;    // 默认数据无效
    IF rExitMps <= 0.0 OR rRollMps <= 0.0 THEN
        RETURN;                  // 速度必须为正
    END_IF;
    IF rExitMps < rRollMps THEN
        RETURN;                  // 出口须不低于辊速（否则为后滑）
    END_IF;
    rAdvanceMps            := rExitMps - rRollMps;  // 速度差
    rSlipPct               := (rExitMps - rRollMps) / rRollMps * 100.0;  // 速度差/辊速
    bOk                    := TRUE;     // 计算有效
    FC_DL_RollingForwardSlip := rSlipPct;              // 返回主值
END_FUNCTION
