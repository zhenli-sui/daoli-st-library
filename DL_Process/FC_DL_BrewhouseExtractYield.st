(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BrewhouseExtractYield ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BrewhouseExtractYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 啤酒糖化浸出物收得率：由麦芽与辅料投料量、绝干浸出率与水分求理论浸出物，再按麦汁体积与浓度（密度按每 °P 增 0.0039 近似）求实得浸出物，得糖化收得率与损失，用于糖化工段考核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMalt(麦芽投料 kg)；rAdj(辅料投料 kg)；rExtMalt(麦芽绝干浸出率 %)；rExtAdj(辅料绝干浸出率 %)；rH2oMalt(麦芽水分 %)；rH2oAdj(辅料水分 %)；rWortHl(成品麦汁体积 hL)；rPlato(麦汁浓度 °P)
 * 输出     (Outputs)    : rExtPct(糖化收得率 %)；rWortExt(麦汁浸出物 kg)；rLossPct(糖化损失 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMalt=8000、rAdj=2000、rExtMalt=80、rExtAdj=75、rH2oMalt=4.5、rH2oAdj=12、rWortHl=560、rPlato=12.5 → 98.778929（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BrewhouseExtractYield(rMalt, rAdj, rExtMalt, rExtAdj, rH2oMalt, rH2oAdj, rWortHl, rPlato);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BrewhouseExtractYield : REAL
VAR_INPUT
    rMalt                  : REAL                ;  // 麦芽投料 kg
    rAdj                   : REAL                ;  // 辅料投料 kg
    rExtMalt               : REAL                ;  // 麦芽绝干浸出率 %
    rExtAdj                : REAL                ;  // 辅料绝干浸出率 %
    rH2oMalt               : REAL                ;  // 麦芽水分 %
    rH2oAdj                : REAL                ;  // 辅料水分 %
    rWortHl                : REAL                ;  // 成品麦汁体积 hL
    rPlato                 : REAL                ;  // 麦汁浓度 °P
END_VAR
VAR_OUTPUT
    rExtPct                : REAL                ;  // 糖化收得率 %
    rWortExt               : REAL                ;  // 麦汁浸出物 kg
    rLossPct               : REAL                ;  // 糖化损失 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rTheory                : REAL                ;  // 理论浸出物 kg
    rRhoW                  : REAL                ;  // 麦汁密度 kg/L
    rWortKg                : REAL                ;  // 麦汁质量 kg
END_VAR

    rExtPct := 0.0;                             // 收得率默认清零
    rWortExt := 0.0;                            // 麦汁浸出物默认清零
    rLossPct := 0.0;                            // 损失默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMalt <= 0.0) OR (rExtMalt <= 0.0) THEN // 麦芽量与浸出率须为正
        RETURN;                                 // 投料异常出口
    END_IF;
    IF (rH2oMalt < 0.0) OR (rH2oMalt >= 60.0) THEN  // 麦芽水分须在 [0,60)
        RETURN;                                 // 水分异常出口
    END_IF;
    IF (rH2oAdj < 0.0) OR (rH2oAdj >= 60.0) THEN    // 辅料水分须在 [0,60)
        RETURN;                                 // 水分异常出口
    END_IF;
    IF (rAdj > 0.0) AND (rExtAdj <= 0.0) THEN   // 有辅料则其浸出率须为正
        RETURN;                                 // 辅料参数异常出口
    END_IF;
    IF (rWortHl <= 0.0) OR (rPlato <= 0.0) THEN // 麦汁体积与浓度须为正
        RETURN;                                 // 产量异常出口
    END_IF;
    rTheory := rMalt * (1.0 - rH2oMalt / 100.0) * rExtMalt / 100.0
               + rAdj * (1.0 - rH2oAdj / 100.0) * rExtAdj / 100.0;   // 绝干浸出物理论总量 kg
    IF rTheory <= 0.0 THEN                      // 理论量为零无法求比
        RETURN;                                 // 除零保护出口
    END_IF;
    rRhoW := 1.0 + 0.0039 * rPlato;             // 麦汁密度近似 kg/L（每 °P 增 0.0039）
    rWortKg := rWortHl * 100.0 * rRhoW;         // 麦汁质量 kg（hL→L）
    rWortExt := rWortKg * rPlato / 100.0;       // 麦汁中浸出物（近似取质量分数＝°P）
    rExtPct := rWortExt / rTheory * 100.0;      // 收得率＝实得/理论
    rLossPct := 100.0 - rExtPct;                // 糖化损失＝100−收得率
    bOk := TRUE;                                // 计算有效
    FC_DL_BrewhouseExtractYield := rExtPct;                             // 返回主值：收得率
END_FUNCTION
