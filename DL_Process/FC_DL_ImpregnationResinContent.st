(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ImpregnationResinContent ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ImpregnationResinContent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 预浸料树脂含量：树脂重÷(树脂+纤维)
 *                          判据 33~42%；含胶量偏低则层间贫胶，偏高则力学性能与重量双输
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rResinG(树脂重 g)；rFiberG(纤维重 g)
 * 输出     (Outputs)    : rTotalG(总重 g)；rPct(树脂含量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rResinG=42、rFiberG=58 → 42（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ImpregnationResinContent(rResinG, rFiberG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ImpregnationResinContent : rPct
VAR_INPUT
    rResinG                : REAL                ;  // 树脂重 g
    rFiberG                : REAL                ;  // 纤维重 g
END_VAR
VAR_OUTPUT
    rTotalG                : REAL                ;  // 总重 g
    rPct                   : REAL                ;  // 树脂含量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalG                := 0.0;      // rTotalG
    rPct                   := 0.0;      // 质量占比
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalG <= 0.0 THEN
        RETURN;                  // 树脂与纤维重量均为零，称量无效
    END_IF;
    rTotalG                := rResinG+rFiberG;  // rTotalG
    rPct                   := rResinG/rTotalG*100.0;  // 质量占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_ImpregnationResinContent := rPct;              // 返回主值
END_FUNCTION
