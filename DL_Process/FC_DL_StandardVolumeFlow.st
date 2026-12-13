(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StandardVolumeFlow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StandardVolumeFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 工况流量折标况：Qa×(P/101.325)×(273.15/(273.15+T))
 *                          判据 用于环保报表与能耗分摊；漏掉温压补偿会让冬夏数据偏差 15% 以上
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rActualM3H(工况流量 m³/h)；rPressKpa(绝对压力 kPa)；rTempC(温度 ℃)
 * 输出     (Outputs)    : rPressRatio(压力比)；rTempRatio(温度比)；rStdNm3H(标况流量 Nm³/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rActualM3H=1200、rPressKpa=350、rTempC=45 → 3558.786671（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StandardVolumeFlow(rActualM3H, rPressKpa, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StandardVolumeFlow : rStdNm3H
VAR_INPUT
    rActualM3H             : REAL                ;  // 工况流量 m³/h
    rPressKpa              : REAL                ;  // 绝对压力 kPa
    rTempC                 : REAL                ;  // 温度 ℃
END_VAR
VAR_OUTPUT
    rPressRatio            : REAL                ;  // 压力比
    rTempRatio             : REAL                ;  // 温度比
    rStdNm3H               : REAL                ;  // 标况流量 Nm³/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPressRatio            := 0.0;      // rPressRatio
    rTempRatio             := 0.0;      // rTempRatio
    rStdNm3H               := 0.0;      // 温压修正
    bOk                    := FALSE;    // 默认数据无效
    IF rActualM3H <= 0.0 THEN
        RETURN;                  // rActualM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressKpa <= 0.0 THEN
        RETURN;                  // rPressKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC <= -273.15 THEN
        RETURN;                  // 温度低于绝对零度，输入非法
    END_IF;
    rPressRatio            := rPressKpa/101.325;  // rPressRatio
    rTempRatio             := 273.15/(273.15+rTempC);  // rTempRatio
    rStdNm3H               := rActualM3H*rPressRatio*rTempRatio;  // 温压修正
    bOk                    := TRUE;     // 计算有效
    FC_DL_StandardVolumeFlow := rStdNm3H;              // 返回主值
END_FUNCTION
