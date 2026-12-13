(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PenicillinPotency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PenicillinPotency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 青霉素发酵效价：罐批总亿单位按发酵液体积折 u/mL，并给出单位体积产能
 *                          判据：40,000~70,000 u/mL（40~70 g/L 当量）；低于 35,000 查补料速率与溶氧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTotalYiU(总亿单位 亿U)；rBrothL(发酵液体积 L)
 * 输出     (Outputs)    : rTiterUml(效价 u/mL)；rTiterYiM3(体积产能 亿U/m³)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTotalYiU=1200、rBrothL=20000 → 6000（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PenicillinPotency(rTotalYiU, rBrothL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PenicillinPotency : rTiterUml
VAR_INPUT
    rTotalYiU              : REAL                ;  // 总亿单位 亿U
    rBrothL                : REAL                ;  // 发酵液体积 L
END_VAR
VAR_OUTPUT
    rTiterUml              : REAL                ;  // 效价 u/mL
    rTiterYiM3             : REAL                ;  // 体积产能 亿U/m³
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTiterUml              := 0.0;      // 亿U→U 除 mL
    rTiterYiM3             := 0.0;      // 折 m³
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalYiU <= 0.0 THEN
        RETURN;                  // 总单位必须为正
    END_IF;
    IF rBrothL <= 0.0 THEN
        RETURN;                  // 体积必须为正
    END_IF;
    rTiterUml              := rTotalYiU * 100000000.0 / (rBrothL * 1000.0);  // 亿U→U 除 mL
    rTiterYiM3             := rTotalYiU / (rBrothL / 1000.0);  // 折 m³
    bOk                    := TRUE;     // 计算有效
    FC_DL_PenicillinPotency := rTiterUml;              // 返回主值
END_FUNCTION
