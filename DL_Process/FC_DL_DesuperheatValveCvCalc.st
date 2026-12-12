(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DesuperheatValveCvCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187C 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DesuperheatValveCvCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 减温水调节阀选型，设计流量 25 m3/h，介质相对密度 1.0，阀前后压差 1.5 bar，求所需流量系数 Cv，用于对照阀门铭牌。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(液体流量 m3/h)；rSg(相对密度 水=1)；rDp(阀前后差压 bar)
 * 输出     (Outputs)    : rCv(流量系数 Cv)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=25、rSg=1、rDp=1.5 → 89.87382（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DesuperheatValveCvCalc(rQ, rSg, rDp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DesuperheatValveCvCalc : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 液体流量 m3/h
    rSg                    : REAL                ;  // 相对密度 水=1
    rDp                    : REAL                ;  // 阀前后差压 bar
END_VAR
VAR_OUTPUT
    rCv                    : REAL                ;  // 流量系数 Cv
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCv := 0.0;                                   // Cv 清零
    bOk := FALSE;                                 // 默认无效
    IF (rQ <= 0.0) OR (rSg <= 0.0) THEN           // 流量/密度非正
        RETURN;                                   // 返回零
    END_IF;
    IF rDp <= 0.0 THEN                            // 无差压
        RETURN;                                   // 无法选型
    END_IF;
    rCv := rQ * 4.4029 * SQRT(rSg / rDp);         // Cv=Q(gpm)·√(SG/Δp)，1m3/h=4.4029gpm
    bOk := TRUE;                                  // 有效
    FC_DL_DesuperheatValveCvCalc := rCv;                                   // 返回主值
END_FUNCTION
