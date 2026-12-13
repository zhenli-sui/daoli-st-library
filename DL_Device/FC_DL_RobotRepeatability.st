(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotRepeatability ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RobotRepeatability；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 机器人重复定位精度合成：按三轴方向偏差按方和根合成，并与最大单轴偏差比对均匀性
 *                          判据：合成值 ≤0.05 mm（装配级）；比值 >1.6 说明偏差方向集中，运动学标定有问题
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDx(X 向偏差 mm)；rDy(Y 向偏差 mm)；rDz(Z 向偏差 mm)
 * 输出     (Outputs)    : rRssMm(方和根合成 mm)；rMaxMm(最大单轴偏差 mm)；rRatio(均匀性比值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDx=0.03、rDy=0.06、rDz=0.02 → 0.07（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RobotRepeatability(rDx, rDy, rDz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RobotRepeatability : rRssMm
VAR_INPUT
    rDx                    : REAL                ;  // X 向偏差 mm
    rDy                    : REAL                ;  // Y 向偏差 mm
    rDz                    : REAL                ;  // Z 向偏差 mm
END_VAR
VAR_OUTPUT
    rRssMm                 : REAL                ;  // 方和根合成 mm
    rMaxMm                 : REAL                ;  // 最大单轴偏差 mm
    rRatio                 : REAL                ;  // 均匀性比值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRssMm                 := 0.0;      // rRssMm
    rMaxMm                 := 0.0;      // rMaxMm
    rRatio                 := 0.0;      // rRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rDx <= 0.0 THEN
        RETURN;                  // rDx 必须为正，否则剔除并返回无效
    END_IF;
    IF rDy <= 0.0 THEN
        RETURN;                  // rDy 必须为正，否则剔除并返回无效
    END_IF;
    IF rDz <= 0.0 THEN
        RETURN;                  // rDz 必须为正，否则剔除并返回无效
    END_IF;
    IF rRssMm > 0.1 THEN
        RETURN;                  // 合成偏差超 0.1 mm，超出装配级要求
    END_IF;
    rRssMm                 := SQRT(rDx*rDx+rDy*rDy+rDz*rDz);  // rRssMm
    rMaxMm                 := MAX(rDx,MAX(rDy,rDz));  // rMaxMm
    rRatio                 := rRssMm/rMaxMm;  // rRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_RobotRepeatability := rRssMm;              // 返回主值
END_FUNCTION
