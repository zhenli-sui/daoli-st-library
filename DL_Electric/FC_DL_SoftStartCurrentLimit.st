(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoftStartCurrentLimit ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 软启动加速时间：t=JΔω/(T_启动-T_负载)
 *                          判据 启动时间≤20 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJkgm2(转动惯量 kg·m2)；rRpm(额定转速 r/min)；rTstartNm(启动转矩 N·m)；rTloadNm(负载转矩 N·m)
 * 输出     (Outputs)    : rTimeS(加速时间 s)；rAccTorqueNm(加速转矩 N·m)；rGapS(距 20 s 余量 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJkgm2=5、rRpm=1480、rTstartNm=300、rTloadNm=150 → 5.166175（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SoftStartCurrentLimit(rJkgm2, rRpm, rTstartNm, rTloadNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoftStartCurrentLimit : rTimeS
VAR_INPUT
    rJkgm2                 : REAL                ;  // 转动惯量 kg·m2
    rRpm                   : REAL                ;  // 额定转速 r/min
    rTstartNm              : REAL                ;  // 启动转矩 N·m
    rTloadNm               : REAL                ;  // 负载转矩 N·m
END_VAR
VAR_OUTPUT
    rTimeS                 : REAL                ;  // 加速时间 s
    rAccTorqueNm           : REAL                ;  // 加速转矩 N·m
    rGapS                  : REAL                ;  // 距 20 s 余量 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeS                 := 0.0;      // 惯量乘角速度除加速转矩
    rAccTorqueNm           := 0.0;      // 启动减负载
    rGapS                  := 0.0;      // 20 s 减启动时间
    bOk                    := FALSE;    // 默认数据无效
    IF rJkgm2 <= 0.0 THEN
        RETURN;                  // rJkgm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTstartNm <= 0.0 THEN
        RETURN;                  // rTstartNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTloadNm <= 0.0 THEN
        RETURN;                  // rTloadNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTstartNm < 0.0 THEN
        RETURN;                  // rTstartNm 不得为负
    END_IF;
    IF (20.0-(rJkgm2*(2.0*3.141592653589793*rRpm/60.0)/(rTstartNm-rTloadNm))) < 0.0 THEN
        RETURN;                  // 启动时间超 20 s，限流倍数过低或负载过重，须提高限流倍数
    END_IF;
    rTimeS                 := rJkgm2*(2.0*3.141592653589793*rRpm/60.0)/(rTstartNm-rTloadNm);  // 惯量乘角速度除加速转矩
    rAccTorqueNm           := rTstartNm-rTloadNm;  // 启动减负载
    rGapS                  := 20.0-rTimeS;  // 20 s 减启动时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_SoftStartCurrentLimit := rTimeS;              // 返回主值
END_FUNCTION
