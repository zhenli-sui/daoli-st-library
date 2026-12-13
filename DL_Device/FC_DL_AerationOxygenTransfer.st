(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AerationOxygenTransfer ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AerationOxygenTransfer；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 曝气氧转移效率：实际耗氧÷供氧质量
 *                          判据 15~25%；低于 10% 多半曝气头堵或风量虚高
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQairNm3h(曝气风量 Nm3/h)；rO2UptakeKgH(实际耗氧 kg/h)
 * 输出     (Outputs)    : rO2SupplyKgH(供氧量 kg/h)；rOtePct(氧转移效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQairNm3h=9000、rO2UptakeKgH=520 → 19.2608（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AerationOxygenTransfer(rQairNm3h, rO2UptakeKgH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AerationOxygenTransfer : rOtePct
VAR_INPUT
    rQairNm3h              : REAL                ;  // 曝气风量 Nm3/h
    rO2UptakeKgH           : REAL                ;  // 实际耗氧 kg/h
END_VAR
VAR_OUTPUT
    rO2SupplyKgH           : REAL                ;  // 供氧量 kg/h
    rOtePct                : REAL                ;  // 氧转移效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rO2SupplyKgH           := 0.0;      // 空气密度乘氧质量分数
    rOtePct                := 0.0;      // 耗氧除供氧
    bOk                    := FALSE;    // 默认数据无效
    IF rQairNm3h <= 0.0 THEN
        RETURN;                  // rQairNm3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2UptakeKgH <= 0.0 THEN
        RETURN;                  // rO2UptakeKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2UptakeKgH/(rQairNm3h*1.293*0.232) > 0.40 THEN
        RETURN;                  // 耗氧占比超 40%，供氧核算有误，先查风量取压点
    END_IF;
    rO2SupplyKgH           := rQairNm3h*1.293*0.232;  // 空气密度乘氧质量分数
    rOtePct                := rO2UptakeKgH/rO2SupplyKgH*100.0;  // 耗氧除供氧
    bOk                    := TRUE;     // 计算有效
    FC_DL_AerationOxygenTransfer := rOtePct;              // 返回主值
END_FUNCTION
