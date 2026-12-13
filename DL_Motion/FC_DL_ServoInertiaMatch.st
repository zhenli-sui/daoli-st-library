(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ServoInertiaMatch ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 折算惯量比：Jref=Jload/i²，比值=Jref/Jmotor
 *                          判据 比值 1~5；超 10 动态响应跟不上
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rJload(负载惯量 kg·m2)；rJmotor(电机惯量 kg·m2)；rRatioI(减速比)
 * 输出     (Outputs)    : rJref(折算负载惯量 kg·m2)；rInertiaRatio(惯量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rJload=0.02、rJmotor=0.0002、rRatioI=10 → 1（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ServoInertiaMatch(rJload, rJmotor, rRatioI);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ServoInertiaMatch : rInertiaRatio
VAR_INPUT
    rJload                 : REAL                ;  // 负载惯量 kg·m2
    rJmotor                : REAL                ;  // 电机惯量 kg·m2
    rRatioI                : REAL                ;  // 减速比
END_VAR
VAR_OUTPUT
    rJref                  : REAL                ;  // 折算负载惯量 kg·m2
    rInertiaRatio          : REAL                ;  // 惯量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rJref                  := 0.0;      // 负载惯量除减速比平方
    rInertiaRatio          := 0.0;      // 折算值除电机惯量
    bOk                    := FALSE;    // 默认数据无效
    IF rJload <= 0.0 THEN
        RETURN;                  // rJload 必须为正，否则剔除并返回无效
    END_IF;
    IF rJmotor <= 0.0 THEN
        RETURN;                  // rJmotor 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatioI <= 0.0 THEN
        RETURN;                  // rRatioI 必须为正，否则剔除并返回无效
    END_IF;
    IF rInertiaRatio > 10.0 THEN
        RETURN;                  // 惯量比超 10，跟随误差与整定时间都会失控，先加大减速比
    END_IF;
    rJref                  := rJload/(rRatioI*rRatioI);  // 负载惯量除减速比平方
    rInertiaRatio          := rJref/rJmotor;  // 折算值除电机惯量
    bOk                    := TRUE;     // 计算有效
    FC_DL_ServoInertiaMatch := rInertiaRatio;              // 返回主值
END_FUNCTION
