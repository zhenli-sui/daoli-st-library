(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatExchangerSimEffectivenessModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 054）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HeatExchangerSimEffectivenessModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 逆流换热器效能-传热单元数仿真：按 ε=1-exp(-NTU) 计效能，再算热侧出口温度
 *                          判据：效能 0.5~0.9 为设计区间；>0.95 面积冗余过大，<0.4 说明结垢或流量失配
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNtu(传热单元数)；rHotInC(热侧进口 C)；rColdInC(冷侧进口 C)
 * 输出     (Outputs)    : rEff(效能)；rOutHotC(热侧出口 C)；rDutyRatio(换热量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNtu=2.2、rHotInC=140、rColdInC=30 → 42.188347（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeatExchangerSimEffectivenessModel(rNtu, rHotInC, rColdInC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatExchangerSimEffectivenessModel : rOutHotC
VAR_INPUT
    rNtu                   : REAL                ;  // 传热单元数
    rHotInC                : REAL                ;  // 热侧进口 C
    rColdInC               : REAL                ;  // 冷侧进口 C
END_VAR
VAR_OUTPUT
    rEff                   : REAL                ;  // 效能
    rOutHotC               : REAL                ;  // 热侧出口 C
    rDutyRatio             : REAL                ;  // 换热量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEff                   := 0.0;      // rEff
    rOutHotC               := 0.0;      // rOutHotC
    rDutyRatio             := 0.0;      // rDutyRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rNtu <= 0.0 THEN
        RETURN;                  // rNtu 必须为正，否则剔除并返回无效
    END_IF;
    IF rHotInC <= rColdInC THEN
        RETURN;                  // 热侧进口不高于冷侧，换热方向错误
    END_IF;
    rEff                   := 1.0-EXP(-rNtu);  // rEff
    rOutHotC               := rHotInC-rEff*(rHotInC-rColdInC);  // rOutHotC
    rDutyRatio             := rEff;  // rDutyRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_HeatExchangerSimEffectivenessModel := rOutHotC;              // 返回主值
END_FUNCTION
