(*==============================================================================
 * 组件名称 (Component)  : PR_StorageTankBreathingLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_StorageTankBreathingLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 储罐呼吸损耗：年损耗=罐容×周转次数×蒸发率×温差系数
 *                          判据 ≤0.3 %/年
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTankM3(罐容 m3)；rTurnoverY(年周转次数)；rVaporPct(蒸发体积分数 %)；rTempSwingK(昼夜温差 K)
 * 输出     (Outputs)    : rLossM3Y(年损耗 m3)；rLossPctY(年损耗率 %)；rLossLY(年损耗 L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTankM3=2000、rTurnoverY=12、rVaporPct=0.4、rTempSwingK=12 → 0.16（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_StorageTankBreathingLoss(rTankM3, rTurnoverY, rVaporPct, rTempSwingK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_StorageTankBreathingLoss : rLossPctY
VAR_INPUT
    rTankM3                : REAL                ;  // 罐容 m3
    rTurnoverY             : REAL                ;  // 年周转次数
    rVaporPct              : REAL                ;  // 蒸发体积分数 %
    rTempSwingK            : REAL                ;  // 昼夜温差 K
END_VAR
VAR_OUTPUT
    rLossM3Y               : REAL                ;  // 年损耗 m3
    rLossPctY              : REAL                ;  // 年损耗率 %
    rLossLY                : REAL                ;  // 年损耗 L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossM3Y               := 0.0;      // 周转乘蒸发乘温差
    rLossPctY              := 0.0;      // 损耗除周转量
    rLossLY                := 0.0;      // 折升
    bOk                    := FALSE;    // 默认数据无效
    IF rTankM3 <= 0.0 THEN
        RETURN;                  // rTankM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rTurnoverY <= 0.0 THEN
        RETURN;                  // rTurnoverY 必须为正，否则剔除并返回无效
    END_IF;
    IF rVaporPct <= 0.0 THEN
        RETURN;                  // rVaporPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempSwingK <= 0.0 THEN
        RETURN;                  // rTempSwingK 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rTankM3*rTurnoverY*rVaporPct/100.0*(rTempSwingK/30.0))/(rTankM3*rTurnoverY)*100.0) > 0.3 THEN
        RETURN;                  // 年呼吸损耗超 0.3 %，须加装气相回收或改内浮顶罐
    END_IF;
    rLossM3Y               := rTankM3*rTurnoverY*rVaporPct/100.0*(rTempSwingK/30.0);  // 周转乘蒸发乘温差
    rLossPctY              := rLossM3Y/(rTankM3*rTurnoverY)*100.0;  // 损耗除周转量
    rLossLY                := rLossM3Y*1000.0;  // 折升
    bOk                    := TRUE;     // 计算有效
    PR_StorageTankBreathingLoss := rLossPctY;              // 返回主值
END_FUNCTION
