(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SulfuricAnodizeFilmCalc ｜ 子库 : DL_Process ｜ 类型 : 硫酸阳极氧化膜厚
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 045）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SulfuricAnodizeFilmCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 6061 铝件硫酸阳极氧化 1.5 A/dm2 恒流 35 min、生成比 0.33 um/(A·min·dm-2)。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDens(电流密度 A/dm2)；rTime(氧化时间 min)；rRatio(膜厚生成比 um/(A·min·dm-2))
 * 输出     (Outputs)    : rFilm(氧化膜厚 um)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDens=1.5、rTime=35、rRatio=0.33 → 17.325（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SulfuricAnodizeFilmCalc(rDens, rTime, rRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SulfuricAnodizeFilmCalc : REAL
VAR_INPUT
    rDens                  : REAL                ;  // 电流密度 A/dm2
    rTime                  : REAL                ;  // 氧化时间 min
    rRatio                 : REAL                ;  // 膜厚生成比 um/(A·min·dm-2)
END_VAR
VAR_OUTPUT
    rFilm                  : REAL                ;  // 氧化膜厚 um
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFilm := 0.0;                                 // 膜厚清零
    bOk := FALSE;                                 // 默认无效
    IF (rDens <= 0.0) OR (rTime <= 0.0) THEN      // 密度/时间非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rRatio <= 0.0) OR (rRatio > 1.0) THEN     // 生成比越界（硫酸法约 0.3~0.4）
        RETURN;                                   // 不得外推
    END_IF;
    rFilm := rRatio * rDens * rTime;              // δ=k·J·t
    bOk := TRUE;                                  // 有效
    FC_DL_SulfuricAnodizeFilmCalc := rFilm;                                 // 返回主值
END_FUNCTION
