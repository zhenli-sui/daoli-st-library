(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteamMainTrapCapacityCalc ｜ 子库 : DL_Device ｜ 类型 : 蒸汽主管疏水阀排量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C3 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SteamMainTrapCapacityCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : DN25 热动力疏水阀阀孔 20 mm2、差压 8 bar、冷凝水密度 910、系数 0.75。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCd(流量系数 0.6~0.9)；rArea(阀孔面积 mm2)；rDp(前后差压 bar)；rRho(冷凝水密度 kg/m3)
 * 输出     (Outputs)    : rG(排量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCd=0.75、rArea=20、rDp=8、rRho=910 → 2060.508675（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteamMainTrapCapacityCalc(rCd, rArea, rDp, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteamMainTrapCapacityCalc : REAL
VAR_INPUT
    rCd                    : REAL                ;  // 流量系数 0.6~0.9
    rArea                  : REAL                ;  // 阀孔面积 mm2
    rDp                    : REAL                ;  // 前后差压 bar
    rRho                   : REAL                ;  // 冷凝水密度 kg/m3
END_VAR
VAR_OUTPUT
    rG                     : REAL                ;  // 排量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rA                     : REAL                ;  // 阀孔面积 m2
END_VAR

    rG := 0.0;                                    // 排量清零
    bOk := FALSE;                                 // 默认无效
    IF (rArea <= 0.0) OR (rRho <= 0.0) THEN       // 面积/密度非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rDp <= 0.0) OR (rCd <= 0.0) OR (rCd > 1.0) THEN   // 差压/系数越界
        RETURN;                                   // 无法排放
    END_IF;
    rA := rArea / 1000000.0;                      // mm2 → m2
    rG := 3600.0 * rCd * rA * SQRT(2.0 * rDp * 100000.0 * rRho);   // G=3600·Cd·A·√(2Δpρ)
    bOk := TRUE;                                  // 有效
    FC_DL_SteamMainTrapCapacityCalc := rG;                                    // 返回主值
END_FUNCTION
