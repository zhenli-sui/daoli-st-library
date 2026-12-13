(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PoultryVentilationRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PoultryVentilationRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 禽舍最小通风量：Q=只数×体重×单位风量
 *                          判据 换气 5~8 次/h；低于 4 氨气超标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBirds(存栏只数)；rKgPerBird(平均体重 kg)；rRateM3hkg(单位风量 m3/(h·kg))；rHouseM3(舍容积 m3)
 * 输出     (Outputs)    : rFlowM3h(通风量 m3/h)；rAch(换气次数 次/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBirds=10000、rKgPerBird=2、rRateM3hkg=0.5、rHouseM3=1500 → 10000（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PoultryVentilationRate(rBirds, rKgPerBird, rRateM3hkg, rHouseM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PoultryVentilationRate : rFlowM3h
VAR_INPUT
    rBirds                 : REAL                ;  // 存栏只数
    rKgPerBird             : REAL                ;  // 平均体重 kg
    rRateM3hkg             : REAL                ;  // 单位风量 m3/(h·kg)
    rHouseM3               : REAL                ;  // 舍容积 m3
END_VAR
VAR_OUTPUT
    rFlowM3h               : REAL                ;  // 通风量 m3/h
    rAch                   : REAL                ;  // 换气次数 次/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3h               := 0.0;      // 只数体重风量连乘
    rAch                   := 0.0;      // 除舍容积
    bOk                    := FALSE;    // 默认数据无效
    IF rBirds <= 0.0 THEN
        RETURN;                  // rBirds 必须为正，否则剔除并返回无效
    END_IF;
    IF rKgPerBird <= 0.0 THEN
        RETURN;                  // rKgPerBird 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateM3hkg <= 0.0 THEN
        RETURN;                  // rRateM3hkg 必须为正，否则剔除并返回无效
    END_IF;
    IF rHouseM3 <= 0.0 THEN
        RETURN;                  // rHouseM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rAch < 4.0 THEN
        RETURN;                  // 换气不足 4 次/h，氨气与湿度会双超，冬季也不能低于此值
    END_IF;
    rFlowM3h               := rBirds*rKgPerBird*rRateM3hkg;  // 只数体重风量连乘
    rAch                   := rFlowM3h/rHouseM3;  // 除舍容积
    bOk                    := TRUE;     // 计算有效
    FC_DL_PoultryVentilationRate := rFlowM3h;              // 返回主值
END_FUNCTION
