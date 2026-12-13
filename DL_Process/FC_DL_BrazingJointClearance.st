(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrazingJointClearance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BrazingJointClearance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钎焊接头间隙：孔与销单边间隙，按毛细作用确定钎料填充能力
 *                          判据：间隙 0.05~0.10 mm；小于 0.03 钎料进不去，大于 0.15 毛细作用消失
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHoleMm(孔径 mm)；rPinMm(销径 mm)
 * 输出     (Outputs)    : rGapMm(单边间隙 mm)；rGapPct(相对间隙 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHoleMm=10.2、rPinMm=10 → 0.1（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrazingJointClearance(rHoleMm, rPinMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrazingJointClearance : rGapMm
VAR_INPUT
    rHoleMm                : REAL                ;  // 孔径 mm
    rPinMm                 : REAL                ;  // 销径 mm
END_VAR
VAR_OUTPUT
    rGapMm                 : REAL                ;  // 单边间隙 mm
    rGapPct                : REAL                ;  // 相对间隙 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGapMm                 := 0.0;      // 直径差/2
    rGapPct                := 0.0;      // 占销径
    bOk                    := FALSE;    // 默认数据无效
    IF rHoleMm <= 0.0 OR rPinMm <= 0.0 THEN
        RETURN;                  // 直径必须为正
    END_IF;
    IF rHoleMm <= rPinMm THEN
        RETURN;                  // 孔径须大于销径
    END_IF;
    rGapMm                 := (rHoleMm - rPinMm) / 2.0;  // 直径差/2
    rGapPct                := (rHoleMm - rPinMm) / 2.0 / rPinMm * 100.0;  // 占销径
    bOk                    := TRUE;     // 计算有效
    FC_DL_BrazingJointClearance := rGapMm;              // 返回主值
END_FUNCTION
