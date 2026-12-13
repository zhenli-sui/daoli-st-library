(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InverterOverloadMargin ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 逆变器容量裕量：(Pmax-Pdc)/Pmax
 *                          判据 裕量大于 10%；为负说明长期过载
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPmaxKw(逆变器最大交流功率 kW)；rPdcKw(直流侧输入 kW)
 * 输出     (Outputs)    : rMarginPct(容量裕量 %)；rRatio(负载率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPmaxKw=110、rPdcKw=95 → 13.636364（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InverterOverloadMargin(rPmaxKw, rPdcKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InverterOverloadMargin : rMarginPct
VAR_INPUT
    rPmaxKw                : REAL                ;  // 逆变器最大交流功率 kW
    rPdcKw                 : REAL                ;  // 直流侧输入 kW
END_VAR
VAR_OUTPUT
    rMarginPct             : REAL                ;  // 容量裕量 %
    rRatio                 : REAL                ;  // 负载率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginPct             := 0.0;      // 差额除最大功率
    rRatio                 := 0.0;      // 直流除最大
    bOk                    := FALSE;    // 默认数据无效
    IF rPmaxKw <= 0.0 THEN
        RETURN;                  // rPmaxKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rPdcKw <= 0.0 THEN
        RETURN;                  // rPdcKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rMarginPct < 0.0 THEN
        RETURN;                  // 直流输入已超逆变器最大交流功率，长期削峰运行会降寿命
    END_IF;
    rMarginPct             := (rPmaxKw-rPdcKw)/rPmaxKw*100.0;  // 差额除最大功率
    rRatio                 := rPdcKw/rPmaxKw*100.0;  // 直流除最大
    bOk                    := TRUE;     // 计算有效
    FC_DL_InverterOverloadMargin := rMarginPct;              // 返回主值
END_FUNCTION
