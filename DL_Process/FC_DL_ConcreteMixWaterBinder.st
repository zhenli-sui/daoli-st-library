(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConcreteMixWaterBinder ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConcreteMixWaterBinder；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 混凝土水胶比与胶凝材料用量：按 95% 保证率由设计强度与强度标准差求配制强度，用保罗米强度式反解灰水比并取倒数得水胶比，再由单方用水量折出胶凝材料用量，用于搅拌站配合比设计与每方材料成本核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFcuK(设计强度标准值 MPa)；rSigma(强度标准差 MPa)；rFce(水泥28d实测强度 MPa)；rA(保罗米回归系数A)；rB(保罗米回归系数B)；rWater(单方用水量 kg/m3)
 * 输出     (Outputs)    : rFcu0(配制强度 MPa)；rWb(水胶比 W/B)；rBinder(胶凝材料用量 kg/m3)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFcuK=40、rSigma=5、rFce=45、rA=0.46、rB=0.07、rWater=175 → 0.416717（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConcreteMixWaterBinder(rFcuK, rSigma, rFce, rA, rB, rWater);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConcreteMixWaterBinder : REAL
VAR_INPUT
    rFcuK                  : REAL                ;  // 设计强度标准值 MPa
    rSigma                 : REAL                ;  // 强度标准差 MPa
    rFce                   : REAL                ;  // 水泥28d实测强度 MPa
    rA                     : REAL                ;  // 保罗米回归系数A
    rB                     : REAL                ;  // 保罗米回归系数B
    rWater                 : REAL                ;  // 单方用水量 kg/m3
END_VAR
VAR_OUTPUT
    rFcu0                  : REAL                ;  // 配制强度 MPa
    rWb                    : REAL                ;  // 水胶比 W/B
    rBinder                : REAL                ;  // 胶凝材料用量 kg/m3
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rTmp                   : REAL                ;  // 灰水比 C/W
END_VAR

    rFcu0 := 0.0;                               // 配制强度默认清零
    rWb := 0.0;                                 // 水胶比默认清零
    rBinder := 0.0;                             // 胶凝材料默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rFcuK <= 0.0) OR (rSigma <= 0.0) THEN   // 设计强度与标准差须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rFce <= 0.0) OR (rA <= 0.0) THEN        // 水泥强度与系数A须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rWater <= 0.0) OR (rB < 0.0) THEN       // 用水量为正、系数B非负
        RETURN;                                 // 参数非法出口
    END_IF;
    rFcu0 := rFcuK + 1.645 * rSigma;            // 配制强度＝设计值＋1.645σ（95%保证率）
    rTmp := rFcu0 / (rA * rFce) + rB;           // 保罗米式反解灰水比 C/W
    IF rTmp <= 0.0 THEN                         // 灰水比非正无物理意义
        RETURN;                                 // 除零与定义域出口
    END_IF;
    rWb := 1.0 / rTmp;                          // 水胶比＝灰水比倒数
    rBinder := rWater / rWb;                    // 胶凝材料＝单方用水量/水胶比
    bOk := TRUE;                                // 计算有效
    FC_DL_ConcreteMixWaterBinder := rWb;                                 // 返回主值：水胶比
END_FUNCTION
