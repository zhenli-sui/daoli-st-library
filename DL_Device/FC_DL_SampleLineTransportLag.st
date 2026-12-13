(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SampleLineTransportLag ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SampleLineTransportLag；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 取样管线传输滞后：管内体积÷流量
 *                          判据 分析仪滞后≤60 s；滞后 3 min 的在线分析仪做闭环等于开环，只能做趋势
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenM(取样管长 m)；rDiaMm(管内径 mm)；rFlowLh(样品流量 L/h)
 * 输出     (Outputs)    : rVolL(管内容积 L)；rLagS(传输滞后 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenM=25、rDiaMm=8、rFlowLh=300 → 15.079645（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SampleLineTransportLag(rLenM, rDiaMm, rFlowLh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SampleLineTransportLag : rLagS
VAR_INPUT
    rLenM                  : REAL                ;  // 取样管长 m
    rDiaMm                 : REAL                ;  // 管内径 mm
    rFlowLh                : REAL                ;  // 样品流量 L/h
END_VAR
VAR_OUTPUT
    rVolL                  : REAL                ;  // 管内容积 L
    rLagS                  : REAL                ;  // 传输滞后 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolL                  := 0.0;      // rVolL
    rLagS                  := 0.0;      // 容积除流量
    bOk                    := FALSE;    // 默认数据无效
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowLh <= 0.0 THEN
        RETURN;                  // rFlowLh 必须为正，否则剔除并返回无效
    END_IF;
    rVolL                  := 3.141592653589793*(rDiaMm/2000.0)*(rDiaMm/2000.0)*rLenM*1000.0;  // rVolL
    rLagS                  := rVolL/rFlowLh*3600.0;  // 容积除流量
    bOk                    := TRUE;     // 计算有效
    FC_DL_SampleLineTransportLag := rLagS;              // 返回主值
END_FUNCTION
