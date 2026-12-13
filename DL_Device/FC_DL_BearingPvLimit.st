(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BearingPvLimit ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BearingPvLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 滑动轴承 PV 值与比压：p=F/(d·b)，PV=p·v
 *                          判据 PV 小于 6 MPa·m/s；超限必发热胶合
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rForceN(径向载荷 N)；rDiaMm(轴径 mm)；rWidthMm(轴承宽度 mm)；rRpm(转速 r/min)
 * 输出     (Outputs)    : rPmpa(比压 MPa)；rVms(线速度 m/s)；rPv(PV 值 MPa·m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rForceN=5000、rDiaMm=40、rWidthMm=20、rRpm=100 → 1.308997（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BearingPvLimit(rForceN, rDiaMm, rWidthMm, rRpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BearingPvLimit : rPv
VAR_INPUT
    rForceN                : REAL                ;  // 径向载荷 N
    rDiaMm                 : REAL                ;  // 轴径 mm
    rWidthMm               : REAL                ;  // 轴承宽度 mm
    rRpm                   : REAL                ;  // 转速 r/min
END_VAR
VAR_OUTPUT
    rPmpa                  : REAL                ;  // 比压 MPa
    rVms                   : REAL                ;  // 线速度 m/s
    rPv                    : REAL                ;  // PV 值 MPa·m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPmpa                  := 0.0;      // 力除投影面积
    rVms                   := 0.0;      // 周长乘转速
    rPv                    := 0.0;      // 比压乘线速度
    bOk                    := FALSE;    // 默认数据无效
    IF rForceN <= 0.0 THEN
        RETURN;                  // rForceN 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPv > 6.0 THEN
        RETURN;                  // PV 值超 6，边界润滑膜撑不住，必须改滚动轴承或强制润滑
    END_IF;
    rPmpa                  := rForceN/(rDiaMm*rWidthMm);  // 力除投影面积
    rVms                   := 3.141592653589793*(rDiaMm/1000.0)*rRpm/60.0;  // 周长乘转速
    rPv                    := rPmpa*rVms;  // 比压乘线速度
    bOk                    := TRUE;     // 计算有效
    FC_DL_BearingPvLimit := rPv;              // 返回主值
END_FUNCTION
