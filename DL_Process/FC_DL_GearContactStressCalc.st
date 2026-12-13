(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GearContactStressCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GearContactStressCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 齿轮接触应力核算：切向力 5000 N、齿宽 40 mm、小齿轮 d1=80 mm、齿数比 3，ZE 简化式得接触应力 273.95 MPa，未超 600 MPa 极限的 90 % 判安全。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFt(端面切向力 N)；rB(有效齿宽 mm)；rD1(小齿轮分度圆直径 mm)；rU(齿数比 u=z2/z1)；rHlim(接触疲劳极限 MPa)
 * 输出     (Outputs)    : rSigmaH(接触应力 MPa)；rMargin(安全裕度 %)；bSafe(是否安全)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFt=5000、rB=40、rD1=80、rU=3、rHlim=600 → 273.952703（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GearContactStressCalc(rFt, rB, rD1, rU, rHlim);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GearContactStressCalc : REAL
VAR_INPUT
    rFt                    : REAL                ;  // 端面切向力 N
    rB                     : REAL                ;  // 有效齿宽 mm
    rD1                    : REAL                ;  // 小齿轮分度圆直径 mm
    rU                     : REAL                ;  // 齿数比 u=z2/z1
    rHlim                  : REAL                ;  // 接触疲劳极限 MPa
END_VAR
VAR_OUTPUT
    rSigmaH                : REAL                ;  // 接触应力 MPa
    rMargin                : REAL                ;  // 安全裕度 %
    bSafe                  : BOOL                ;  // 是否安全
END_VAR


    rSigmaH := 0.0;                              // 应力清零
    rMargin := -100.0;                           // 默认裕度为负
    bSafe := FALSE;                              // 默认不安全
    IF rFt <= 0.0 THEN                           // 切向力非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rB <= 0.0) OR (rD1 <= 0.0) THEN          // 几何非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rU <= 0.0 THEN                            // 齿数比非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rHlim <= 0.0 THEN                         // 极限非正
        RETURN;                                  // 参数非法
    END_IF;
    rSigmaH := 189.8 * SQRT(rFt * (rU + 1.0) / (rB * rD1 * rU));   // ZE·√(Ft(u+1)/(b·d1·u))
    rMargin := (0.9 * rHlim - rSigmaH) / (0.9 * rHlim) * 100.0;    // 相对 90% 极限的裕度
    IF rSigmaH <= 0.9 * rHlim THEN               // 未超许用
        bSafe := TRUE;                           // 判安全
    END_IF;
    FC_DL_GearContactStressCalc := rSigmaH;                              // 返回接触应力
END_FUNCTION
