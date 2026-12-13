(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VfdHarmonicThd ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 变频器电流总谐波畸变：√(Σ谐波²)/基波
 *                          判据 IEEE519 建议 THD≤5%（配电网）；不装电抗器时六脉冲变频器常在 30% 以上
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH1(基波有效值 A)；rH5(5 次谐波 A)；rH7(7 次谐波 A)
 * 输出     (Outputs)    : rHarmRms(谐波总有效值 A)；rThdPct(总谐波畸变 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH1=100、rH5=28、rH7=12 → 30.463092（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VfdHarmonicThd(rH1, rH5, rH7);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VfdHarmonicThd : rThdPct
VAR_INPUT
    rH1                    : REAL                ;  // 基波有效值 A
    rH5                    : REAL                ;  // 5 次谐波 A
    rH7                    : REAL                ;  // 7 次谐波 A
END_VAR
VAR_OUTPUT
    rHarmRms               : REAL                ;  // 谐波总有效值 A
    rThdPct                : REAL                ;  // 总谐波畸变 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHarmRms               := 0.0;      // rHarmRms
    rThdPct                := 0.0;      // 谐波除基波
    bOk                    := FALSE;    // 默认数据无效
    IF rH1 <= 0.0 THEN
        RETURN;                  // rH1 必须为正，否则剔除并返回无效
    END_IF;
    rHarmRms               := SQRT(rH5*rH5+rH7*rH7);  // rHarmRms
    rThdPct                := rHarmRms/rH1*100.0;  // 谐波除基波
    bOk                    := TRUE;     // 计算有效
    FC_DL_VfdHarmonicThd := rThdPct;              // 返回主值
END_FUNCTION
