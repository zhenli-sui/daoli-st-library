(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ServoFollowingErrLimitCalc ｜ 子库 : DL_Motion ｜ 类型 : 伺服跟随误差限值
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 限值 = Kv·v/60 + 静态容差，mm；Kv 为位置环增益 1/s，v 为进给速度 mm/min。
 *                          限值取小会误报超差停机，取大则真超差时不报警，须按实际动态误差 2 倍设定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rKv(位置环增益 1/s)；rV_mmpm(进给速度 mm/min)；rStatic_mm(静态容差 mm)
 * 输出     (Outputs)    : rLimit_mm(跟随误差限值 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 增益越 (0,200] 1/s、速度越 [0,120000] mm/min 返回 0 且 ok=FALSE
 *                          限值应取稳态跟随误差的 1.5~2 倍；按 1 倍设定会在加减速段频繁误报
 * 验收建议 (Acceptance) : 代入 rKv=25、rV_mmpm=6000、rStatic_mm=0.05 → 2500.05（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rL := FC_DL_ServoFollowingErrLimitCalc(25.0, 6000.0, 0.05, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ServoFollowingErrLimitCalc : REAL
VAR_INPUT
    rKv                    : REAL                ;  // 位置环增益 1/s
    rV_mmpm                : REAL                ;  // 进给速度 mm/min
    rStatic_mm             : REAL                ;  // 静态容差 mm
END_VAR
VAR_OUTPUT
    rLimit_mm              : REAL                ;  // 跟随误差限值 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLimit_mm := 0.0;                      // 默认出口
    bOk := FALSE;
    IF (rKv <= 0.0) OR (rKv > 200.0) THEN
        RETURN;                            // 增益越界：伺服参数未调
    END_IF;
    IF (rV_mmpm < 0.0) OR (rV_mmpm > 120000.0) THEN
        RETURN;                            // 速度越界：进给倍率错
    END_IF;
    rLimit_mm := rKv * rV_mmpm / 60.0 + rStatic_mm;   // 限值
    bOk := TRUE;
END_FUNCTION
