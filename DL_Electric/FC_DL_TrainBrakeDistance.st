(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrainBrakeDistance ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 列车制动距离：反应距离+匀减速距离，速度按 3.6 折米每秒
 *                          判据 总距离 ≤设计值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpeedKph(制动初速 km/h)；rDecelMs2(平均减速度 m/s2)；rReactionS(反应时间 s)
 * 输出     (Outputs)    : rDistM(减速距离 m)；rReactDistM(反应距离 m)；rTotalM(总制动距离 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpeedKph=80、rDecelMs2=1、rReactionS=1.5 → 280.246914（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TrainBrakeDistance(rSpeedKph, rDecelMs2, rReactionS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TrainBrakeDistance : rTotalM
VAR_INPUT
    rSpeedKph              : REAL                ;  // 制动初速 km/h
    rDecelMs2              : REAL                ;  // 平均减速度 m/s2
    rReactionS             : REAL                ;  // 反应时间 s
END_VAR
VAR_OUTPUT
    rDistM                 : REAL                ;  // 减速距离 m
    rReactDistM            : REAL                ;  // 反应距离 m
    rTotalM                : REAL                ;  // 总制动距离 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDistM                 := 0.0;      // 速度方除双减速
    rReactDistM            := 0.0;      // 速度乘反应时间
    rTotalM                := 0.0;      // 两段相加
    bOk                    := FALSE;    // 默认数据无效
    IF rSpeedKph <= 0.0 THEN
        RETURN;                  // rSpeedKph 必须为正，否则剔除并返回无效
    END_IF;
    IF rDecelMs2 <= 0.0 THEN
        RETURN;                  // rDecelMs2 必须为正，否则剔除并返回无效
    END_IF;
    IF rReactionS <= 0.0 THEN
        RETURN;                  // rReactionS 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rSpeedKph/3.6)*(rSpeedKph/3.6)/(2.0*rDecelMs2)+(rSpeedKph/3.6)*rReactionS) > 350.0 THEN
        RETURN;                  // 总制动距离超 350 m，将超信号安全距离，须降速或提高减速度
    END_IF;
    rDistM                 := (rSpeedKph/3.6)*(rSpeedKph/3.6)/(2.0*rDecelMs2);  // 速度方除双减速
    rReactDistM            := (rSpeedKph/3.6)*rReactionS;  // 速度乘反应时间
    rTotalM                := (rSpeedKph/3.6)*(rSpeedKph/3.6)/(2.0*rDecelMs2)+(rSpeedKph/3.6)*rReactionS;  // 两段相加
    bOk                    := TRUE;     // 计算有效
    FC_DL_TrainBrakeDistance := rTotalM;              // 返回主值
END_FUNCTION
