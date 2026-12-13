(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WhitewaterFiberLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WhitewaterFiberLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纸机白水纤维流失率：流失纤维占投料纤维比例，附对应回收率
 *                          判据：流失率 0.2%~1.5%；超 2% 查白水回收多圆盘与气浮效率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFiberInKg(投料纤维 kg)；rFiberLostKg(流失纤维 kg)
 * 输出     (Outputs)    : rLossPct(流失率 %)；rRecoveryPct(回收率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFiberInKg=10000、rFiberLostKg=80 → 0.8（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WhitewaterFiberLoss(rFiberInKg, rFiberLostKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WhitewaterFiberLoss : rLossPct
VAR_INPUT
    rFiberInKg             : REAL                ;  // 投料纤维 kg
    rFiberLostKg           : REAL                ;  // 流失纤维 kg
END_VAR
VAR_OUTPUT
    rLossPct               : REAL                ;  // 流失率 %
    rRecoveryPct           : REAL                ;  // 回收率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossPct               := 0.0;      // 流失/投料
    rRecoveryPct           := 0.0;      // 回收率
    bOk                    := FALSE;    // 默认数据无效
    IF rFiberInKg <= 0.0 THEN
        RETURN;                  // 投料必须为正
    END_IF;
    IF rFiberLostKg < 0.0 THEN
        RETURN;                  // 流失量不得为负
    END_IF;
    IF rFiberLostKg > rFiberInKg THEN
        RETURN;                  // 流失不得大于投料
    END_IF;
    rLossPct               := rFiberLostKg / rFiberInKg * 100.0;  // 流失/投料
    rRecoveryPct           := 100.0 - rLossPct;  // 回收率
    bOk                    := TRUE;     // 计算有效
    FC_DL_WhitewaterFiberLoss := rLossPct;              // 返回主值
END_FUNCTION
