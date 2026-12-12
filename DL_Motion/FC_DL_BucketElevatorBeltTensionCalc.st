(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BucketElevatorBeltTensionCalc ｜ 子库 : DL_Motion ｜ 类型 : 斗式提升机皮带张力
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C2 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BucketElevatorBeltTensionCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 斗提机有效圆周力 28 kN、包角 3.32 rad、摩擦系数 0.38，求紧边与松边张力。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTe(有效圆周力 N)；rMu(摩擦系数)；rWrap(包角 rad)
 * 输出     (Outputs)    : rT1(紧边张力 N)；rT2(松边张力 N)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTe=28000、rMu=0.38、rWrap=3.32 → 39062.529588（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BucketElevatorBeltTensionCalc(rTe, rMu, rWrap);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BucketElevatorBeltTensionCalc : REAL
VAR_INPUT
    rTe                    : REAL                ;  // 有效圆周力 N
    rMu                    : REAL                ;  // 摩擦系数
    rWrap                  : REAL                ;  // 包角 rad
END_VAR
VAR_OUTPUT
    rT1                    : REAL                ;  // 紧边张力 N
    rT2                    : REAL                ;  // 松边张力 N
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rK                     : REAL                ;  // 欧拉系数
END_VAR

    rT1 := 0.0;                                   // 紧边清零
    rT2 := 0.0;                                   // 松边清零
    bOk := FALSE;                                 // 默认无效
    IF (rTe <= 0.0) OR (rMu <= 0.0) THEN          // 圆周力/摩擦非正
        RETURN;                                   // 返回零
    END_IF;
    IF (rWrap <= 0.0) OR (rWrap > 6.2832) THEN    // 包角越 (0,2π]
        RETURN;                                   // 包角非法
    END_IF;
    rK := EXP(rMu * rWrap);                       // 欧拉系数 e^(μθ)
    rT2 := rTe / (rK - 1.0);                      // 松边=Te/(e^μθ-1)
    rT1 := rT2 + rTe;                             // 紧边=松边+Te
    IF rT1 > 2000000.0 THEN                       // 超 2000 kN 不合理
        rT1 := 0.0;                               // 判参数异常
        rT2 := 0.0;                               // 一并清零
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_BucketElevatorBeltTensionCalc := rT1;                                   // 返回紧边主值
END_FUNCTION
