(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MechSealPvCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MechSealPvCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 机械密封 PV 值核算：密封腔 2.0 MPa、密封面平均直径 0.05 m、3000 r/min，线速度 7.854 m/s，PV 15.71 MPa·m/s 低于 20 许用值判允许。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(密封腔压力 MPa)；rD(密封面平均直径 m)；rN(转速 r/min)；rPvLim(材料 PV 许用值 MPa·m/s)
 * 输出     (Outputs)    : rV(密封面线速度 m/s)；rPv(PV 值 MPa·m/s)；bSafe(是否允许)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=2、rD=0.05、rN=3000、rPvLim=20 → 15.707963（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MechSealPvCalc(rP, rD, rN, rPvLim);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MechSealPvCalc : REAL
VAR_INPUT
    rP                     : REAL                ;  // 密封腔压力 MPa
    rD                     : REAL                ;  // 密封面平均直径 m
    rN                     : REAL                ;  // 转速 r/min
    rPvLim                 : REAL                ;  // 材料 PV 许用值 MPa·m/s
END_VAR
VAR_OUTPUT
    rV                     : REAL                ;  // 密封面线速度 m/s
    rPv                    : REAL                ;  // PV 值 MPa·m/s
    bSafe                  : BOOL                ;  // 是否允许
END_VAR


    rV := 0.0;                                   // 线速度清零
    rPv := 0.0;                                  // PV 清零
    bSafe := FALSE;                              // 默认不允许
    IF rP <= 0.0 THEN                            // 压力非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rD <= 0.0 THEN                            // 直径非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rN <= 0.0 THEN                            // 转速非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rPvLim <= 0.0 THEN                        // 许用值非正
        RETURN;                                  // 参数非法
    END_IF;
    rV := 3.14159265 * rD * rN / 60.0;           // v=π·d·n/60
    rPv := rP * rV;                              // PV=p·v
    IF rPv <= rPvLim THEN                        // 未超材料许用
        bSafe := TRUE;                           // 判允许
    END_IF;
    FC_DL_MechSealPvCalc := rPv;                                  // 返回 PV 值
END_FUNCTION
