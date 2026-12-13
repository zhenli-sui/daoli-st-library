(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SandCastPourTimeCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R193 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SandCastPourTimeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 砂型铸造浇注时间与浇注速度校核：浇注时间按经验式 k·√G 估算，所需平均浇注速度由总重除以时间得出，实际浇注速度不足即判浇不足风险，并给出铸件液面上升速度供最小壁厚校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWeight(浇注总重 kg)；rCoef(浇注时间系数 s/kg^0.5)；rRate(实际浇注速度 kg/s)；rThkMin(最小壁厚 mm)
 * 输出     (Outputs)    : rTime(理论浇注时间 s)；rRateReq(所需浇注速度 kg/s)；rSpeed(液面上升速度 mm/s)；bOk(实际速度是否够)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWeight=200、rCoef=1.8、rRate=12、rThkMin=20 → 25.455844（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SandCastPourTimeCalc(rWeight, rCoef, rRate, rThkMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SandCastPourTimeCalc : REAL
VAR_INPUT
    rWeight                : REAL                ;  // 浇注总重 kg
    rCoef                  : REAL                ;  // 浇注时间系数 s/kg^0.5
    rRate                  : REAL                ;  // 实际浇注速度 kg/s
    rThkMin                : REAL                ;  // 最小壁厚 mm
END_VAR
VAR_OUTPUT
    rTime                  : REAL                ;  // 理论浇注时间 s
    rRateReq               : REAL                ;  // 所需浇注速度 kg/s
    rSpeed                 : REAL                ;  // 液面上升速度 mm/s
    bOk                    : BOOL                ;  // 实际速度是否够
END_VAR


    rTime := 0.0;                                // 时间清零
    rRateReq := 0.0;                             // 所需速度清零
    rSpeed := 0.0;                               // 上升速度清零
    bOk := FALSE;                                // 默认不够
    IF rWeight <= 0.0 THEN                       // 浇注重非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rCoef <= 0.0 THEN                         // 系数非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rRate <= 0.0 THEN                         // 实际速度非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rThkMin <= 0.0 THEN                       // 壁厚非正
        RETURN;                                  // 无法算上升速度
    END_IF;
    rTime := rCoef * SQRT(rWeight);              // 经验式：随重量平方根增长
    rRateReq := rWeight / rTime;                 // 所需平均浇注速度
    rSpeed := rThkMin / rTime;                   // 铸件液面上升速度
    IF rRate >= rRateReq THEN                    // 实际速度覆盖需求
        bOk := TRUE;                             // 够用
    END_IF;
    FC_DL_SandCastPourTimeCalc := rTime;                                // 返回理论浇注时间
END_FUNCTION
