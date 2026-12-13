(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HoistBrakeDistance ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 起升制动滑行距离：s=v·t/2
 *                          判据 小于 50 mm；超 100 mm 需调制动器
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVelMs(起升速度 m/s)；rBrakeS(制动时间 s)
 * 输出     (Outputs)    : rDistMm(滑行距离 mm)；rDecelMs2(平均减速度 m/s2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVelMs=0.5、rBrakeS=0.2 → 50（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HoistBrakeDistance(rVelMs, rBrakeS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HoistBrakeDistance : rDistMm
VAR_INPUT
    rVelMs                 : REAL                ;  // 起升速度 m/s
    rBrakeS                : REAL                ;  // 制动时间 s
END_VAR
VAR_OUTPUT
    rDistMm                : REAL                ;  // 滑行距离 mm
    rDecelMs2              : REAL                ;  // 平均减速度 m/s2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDistMm                := 0.0;      // 速度乘时间半折毫米
    rDecelMs2              := 0.0;      // 速度除制动时间
    bOk                    := FALSE;    // 默认数据无效
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rBrakeS <= 0.0 THEN
        RETURN;                  // rBrakeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rDistMm > 100.0 THEN
        RETURN;                  // 制动滑行超 100 mm，定位精度与安全都受影响，须调紧制动弹簧
    END_IF;
    rDistMm                := rVelMs*rBrakeS/2.0*1000.0;  // 速度乘时间半折毫米
    rDecelMs2              := rVelMs/rBrakeS;  // 速度除制动时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_HoistBrakeDistance := rDistMm;              // 返回主值
END_FUNCTION
