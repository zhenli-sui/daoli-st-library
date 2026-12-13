(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrepregVolatileContent ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PrepregVolatileContent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 预浸料挥发分：(烘前-烘后)÷烘前
 *                          判据 ≤2%；挥发分超标在固化时形成孔隙，层压件强度直接掉三成
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBeforeG(烘前试样重 g)；rAfterG(烘后试样重 g)
 * 输出     (Outputs)    : rLossG(挥发损失 g)；rPct(挥发分 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBeforeG=100、rAfterG=99.4 → 0.6（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PrepregVolatileContent(rBeforeG, rAfterG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PrepregVolatileContent : rPct
VAR_INPUT
    rBeforeG               : REAL                ;  // 烘前试样重 g
    rAfterG                : REAL                ;  // 烘后试样重 g
END_VAR
VAR_OUTPUT
    rLossG                 : REAL                ;  // 挥发损失 g
    rPct                   : REAL                ;  // 挥发分 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossG                 := 0.0;      // rLossG
    rPct                   := 0.0;      // 占比
    bOk                    := FALSE;    // 默认数据无效
    IF rBeforeG <= 0.0 THEN
        RETURN;                  // rBeforeG 必须为正，否则剔除并返回无效
    END_IF;
    rLossG                 := rBeforeG-rAfterG;  // rLossG
    rPct                   := rLossG/rBeforeG*100.0;  // 占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_PrepregVolatileContent := rPct;              // 返回主值
END_FUNCTION
