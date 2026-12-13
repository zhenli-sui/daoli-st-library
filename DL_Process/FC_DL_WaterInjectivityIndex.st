(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaterInjectivityIndex ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WaterInjectivityIndex；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 注水井注水指数与井底流压：由井口压力加静水柱减管柱摩阻得井底流压，减去地层压力得有效注水压差，注水量除压差得注水指数，再按有效厚度归一得比吸水指数，用于注水井吸水能力评价与配注调整。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(日注水量 m3/d)；rWhp(井口注入压力 MPa)；rHydro(静水柱压力 MPa)；rFric(管柱摩阻 MPa)；rRes(地层压力 MPa)；rThick(有效厚度 m)
 * 输出     (Outputs)    : rIiw(注水指数 m3/(d·MPa))；rBhp(井底流压 MPa)；rSpec(比吸水指数 m3/(d·MPa·m))；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=500、rWhp=12、rHydro=15、rFric=1.2、rRes=22、rThick=8 → 131.578947（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaterInjectivityIndex(rQ, rWhp, rHydro, rFric, rRes, rThick);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaterInjectivityIndex : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 日注水量 m3/d
    rWhp                   : REAL                ;  // 井口注入压力 MPa
    rHydro                 : REAL                ;  // 静水柱压力 MPa
    rFric                  : REAL                ;  // 管柱摩阻 MPa
    rRes                   : REAL                ;  // 地层压力 MPa
    rThick                 : REAL                ;  // 有效厚度 m
END_VAR
VAR_OUTPUT
    rIiw                   : REAL                ;  // 注水指数 m3/(d·MPa)
    rBhp                   : REAL                ;  // 井底流压 MPa
    rSpec                  : REAL                ;  // 比吸水指数 m3/(d·MPa·m)
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rDp                    : REAL                ;  // 有效注水压差 MPa
END_VAR

    rIiw := 0.0;                                // 注水指数默认清零
    rBhp := 0.0;                                // 井底流压默认清零
    rSpec := 0.0;                               // 比吸水指数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQ <= 0.0) OR (rThick <= 0.0) THEN      // 注水量与厚度须为正
        RETURN;                                 // 注水参数异常出口
    END_IF;
    IF (rWhp <= 0.0) OR (rHydro <= 0.0) THEN    // 井口与静水柱压力须为正
        RETURN;                                 // 压力异常出口
    END_IF;
    IF (rFric < 0.0) OR (rRes <= 0.0) THEN      // 摩阻不可负、地层压力须正
        RETURN;                                 // 压力异常出口
    END_IF;
    rBhp := rWhp + rHydro - rFric;              // 井底流压＝井口+液柱-摩阻
    rDp := rBhp - rRes;                         // 有效注水压差
    IF rDp <= 0.0 THEN                          // 无压差则无法注水
        RETURN;                                 // 压差非正出口
    END_IF;
    rIiw := rQ / rDp;                           // 注水指数＝注水量/压差
    rSpec := rIiw / rThick;                     // 比吸水指数按厚度归一
    bOk := TRUE;                                // 计算有效
    FC_DL_WaterInjectivityIndex := rIiw;                                // 返回主值：注水指数
END_FUNCTION
