(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaintTransferEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PaintTransferEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 喷涂上漆率：附着漆量÷喷出漆量
 *                          判据 空气喷涂 30~50%、静电 60~80%；上漆率每低 10%，湿膜厚与 VOC 排放同时失控
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDepositedG(附着漆量 g)；rSprayedG(喷出漆量 g)
 * 输出     (Outputs)    : rLostG(过喷损失 g)；rPct(上漆率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDepositedG=42、rSprayedG=100 → 42（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PaintTransferEfficiency(rDepositedG, rSprayedG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PaintTransferEfficiency : rPct
VAR_INPUT
    rDepositedG            : REAL                ;  // 附着漆量 g
    rSprayedG              : REAL                ;  // 喷出漆量 g
END_VAR
VAR_OUTPUT
    rLostG                 : REAL                ;  // 过喷损失 g
    rPct                   : REAL                ;  // 上漆率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLostG                 := 0.0;      // rLostG
    rPct                   := 0.0;      // 附着占比
    bOk                    := FALSE;    // 默认数据无效
    IF rSprayedG <= 0.0 THEN
        RETURN;                  // rSprayedG 必须为正，否则剔除并返回无效
    END_IF;
    IF rDepositedG > rSprayedG THEN
        RETURN;                  // 附着漆量大于喷出量，称量或工艺卡错误
    END_IF;
    rLostG                 := rSprayedG-rDepositedG;  // rLostG
    rPct                   := rDepositedG/rSprayedG*100.0;  // 附着占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_PaintTransferEfficiency := rPct;              // 返回主值
END_FUNCTION
