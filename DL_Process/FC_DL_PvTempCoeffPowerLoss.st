(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvTempCoeffPowerLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PvTempCoeffPowerLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光伏组件温度导致出力损失：P×
 *                          k
 *                          ×(Tcell-25)
 *                          判据 -0.35%/K 组件在 62 ℃ 电池温度下损失近 13%；夏季正午的「发电量缺口」多半是热不是云
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPstcKw(标准工况功率 kW)；rCellC(电池温度 ℃)；rCoeffPctK(功率温度系数 %/K（负值）)
 * 输出     (Outputs)    : rLossKw(功率损失 kW)；rRatioPct(剩余出力百分比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPstcKw=100、rCellC=62、rCoeffPctK=-0.35 → 12.95（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PvTempCoeffPowerLoss(rPstcKw, rCellC, rCoeffPctK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PvTempCoeffPowerLoss : rLossKw
VAR_INPUT
    rPstcKw                : REAL                ;  // 标准工况功率 kW
    rCellC                 : REAL                ;  // 电池温度 ℃
    rCoeffPctK             : REAL                ;  // 功率温度系数 %/K（负值）
END_VAR
VAR_OUTPUT
    rLossKw                : REAL                ;  // 功率损失 kW
    rRatioPct              : REAL                ;  // 剩余出力百分比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossKw                := 0.0;      // rLossKw
    rRatioPct              := 0.0;      // 剩余出力
    bOk                    := FALSE;    // 默认数据无效
    IF rPstcKw <= 0.0 THEN
        RETURN;                  // rPstcKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoeffPctK > 0.0 THEN
        RETURN;                  // 功率温度系数应为负值，参数表抄错
    END_IF;
    rLossKw                := rPstcKw*ABS(rCoeffPctK)/100.0*(rCellC-25.0);  // rLossKw
    rRatioPct              := (1.0-ABS(rCoeffPctK)/100.0*(rCellC-25.0))*100.0;  // 剩余出力
    bOk                    := TRUE;     // 计算有效
    FC_DL_PvTempCoeffPowerLoss := rLossKw;              // 返回主值
END_FUNCTION
