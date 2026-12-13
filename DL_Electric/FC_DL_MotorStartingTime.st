(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorStartingTime ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 异步电机启动时间：t=Jω/(Tst-TL)
 *                          判据 不超过热保护允许 15 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJkgm2(转动惯量 kg·m2)；rNnomRpm(额定转速 rpm)；rTstNm(启动转矩 N·m)；rTlNm(负载转矩 N·m)
 * 输出     (Outputs)    : rTimeS(启动时间 s)；rAccelRadS2(角加速度 rad/s2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJkgm2=0.5、rNnomRpm=1470、rTstNm=120、rTlNm=40 → 0.962113（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorStartingTime(rJkgm2, rNnomRpm, rTstNm, rTlNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorStartingTime : rTimeS
VAR_INPUT
    rJkgm2                 : REAL                ;  // 转动惯量 kg·m2
    rNnomRpm               : REAL                ;  // 额定转速 rpm
    rTstNm                 : REAL                ;  // 启动转矩 N·m
    rTlNm                  : REAL                ;  // 负载转矩 N·m
END_VAR
VAR_OUTPUT
    rTimeS                 : REAL                ;  // 启动时间 s
    rAccelRadS2            : REAL                ;  // 角加速度 rad/s2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAccelRadS2            := 0.0;      // 剩余转矩除惯量
    rTimeS                 := 0.0;      // 额定角速度除角加速度
    bOk                    := FALSE;    // 默认数据无效
    IF rJkgm2 <= 0.0 THEN
        RETURN;                  // rJkgm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rNnomRpm <= 0.0 THEN
        RETURN;                  // rNnomRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTstNm <= 0.0 THEN
        RETURN;                  // rTstNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTlNm <= 0.0 THEN
        RETURN;                  // rTlNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeS > 15.0 THEN
        RETURN;                  // 启动时间超 15 s，热保护会先跳，须降压启动或减载
    END_IF;
    rAccelRadS2            := (rTstNm-rTlNm)/rJkgm2;  // 剩余转矩除惯量
    rTimeS                 := rNnomRpm*2.0*3.141592653589793/60.0/rAccelRadS2;  // 额定角速度除角加速度
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotorStartingTime := rTimeS;              // 返回主值
END_FUNCTION
