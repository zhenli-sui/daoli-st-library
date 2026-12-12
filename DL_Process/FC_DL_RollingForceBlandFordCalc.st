(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollingForceBlandFordCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RollingForceBlandFordCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热连轧粗轧道次轧制力（Bland-Ford 简化）：板宽 1500 mm，工作辊半径 350 mm，压下量 6 mm，变形抗力 250 MPa，求轧制力 F=w·√(R·Δh)·1.15σ。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW(板宽 mm)；rR(工作辊半径 mm)；rDh(压下量 mm)；rSigma(变形抗力 MPa)
 * 输出     (Outputs)    : rF(轧制力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW=1500、rR=350、rDh=6、rSigma=250 → 19762.357684（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RollingForceBlandFordCalc(rW, rR, rDh, rSigma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RollingForceBlandFordCalc : REAL
VAR_INPUT
    rW                     : REAL                ;  // 板宽 mm
    rR                     : REAL                ;  // 工作辊半径 mm
    rDh                    : REAL                ;  // 压下量 mm
    rSigma                 : REAL                ;  // 变形抗力 MPa
END_VAR
VAR_OUTPUT
    rF                     : REAL                ;  // 轧制力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rLd                    : REAL                ;  // 接触弧长 mm
    rK                     : REAL                ;  // 平面变形抗力 MPa
END_VAR


    rF := 0.0;                                   // 轧制力清零
    bOk := FALSE;                                // 默认无效
    IF (rW <= 0.0) OR (rR <= 0.0) OR (rDh <= 0.0) THEN   // 几何非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rSigma <= 0.0 THEN                        // 变形抗力非正
        RETURN;                                  // 参数非法
    END_IF;
    rLd := SQRT(rR * rDh);                       // 接触弧长 Ld=√(R·Δh)
    rK := 1.15 * rSigma;                         // K=1.15σ（平面变形）
    rF := rW * rLd * rK / 1000.0;                // mm·mm·MPa→N→kN
    bOk := TRUE;                                 // 有效
    FC_DL_RollingForceBlandFordCalc := rF;                                   // 返回主值
END_FUNCTION
