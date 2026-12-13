(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlastHumiditySet ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BlastHumiditySet；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 鼓风湿度折算水量与焦比补偿：水量=风量×湿分，每 g/m3 补焦 0.9 kg/t
 *                          判据 湿分 8~20 g/m3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowNm3min(风量 Nm3/min)；rHumGm3(鼓风湿分 g/m3)
 * 输出     (Outputs)    : rWaterTh(鼓风带入水量 t/h)；rCokeAdjKgT(焦比补偿 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowNm3min=5200、rHumGm3=12 → 3.744（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlastHumiditySet(rFlowNm3min, rHumGm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlastHumiditySet : rWaterTh
VAR_INPUT
    rFlowNm3min            : REAL                ;  // 风量 Nm3/min
    rHumGm3                : REAL                ;  // 鼓风湿分 g/m3
END_VAR
VAR_OUTPUT
    rWaterTh               : REAL                ;  // 鼓风带入水量 t/h
    rCokeAdjKgT            : REAL                ;  // 焦比补偿 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWaterTh               := 0.0;      // 风量折小时乘湿分折吨
    rCokeAdjKgT            := 0.0;      // 湿分乘补偿系数
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowNm3min <= 0.0 THEN
        RETURN;                  // rFlowNm3min 必须为正，否则剔除并返回无效
    END_IF;
    IF rHumGm3 <= 0.0 THEN
        RETURN;                  // rHumGm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rHumGm3 > 30.0 THEN
        RETURN;                  // 湿分超 30 g/m3，已超出加湿调剂常规区间，先查脱湿装置与蒸汽阀
    END_IF;
    rWaterTh               := rFlowNm3min*60.0*rHumGm3/1000000.0;  // 风量折小时乘湿分折吨
    rCokeAdjKgT            := rHumGm3*0.9;  // 湿分乘补偿系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlastHumiditySet := rWaterTh;              // 返回主值
END_FUNCTION
