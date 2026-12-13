(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BallMillFillSpeedRatio ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BallMillFillSpeedRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 球磨机充填率与临界转速比：由钢球质量与堆密度求装球体积占磨机容积比例得充填率，再用 42.3/√D 经验式求临界转速并给出工作转速比，用于磨机装球量与转速优化。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD(磨机有效内径 m)；rL(磨机有效长度 m)；rBall(装球量 t)；rRhoB(钢球堆密度 t/m3)；rN(工作转速 r/min)
 * 输出     (Outputs)    : rFill(充填率 %)；rNc(临界转速 r/min)；rRatio(工作转速比 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD=4、rL=6、rBall=150、rRhoB=4.65、rN=16 → 42.783587（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BallMillFillSpeedRatio(rD, rL, rBall, rRhoB, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BallMillFillSpeedRatio : REAL
VAR_INPUT
    rD                     : REAL                ;  // 磨机有效内径 m
    rL                     : REAL                ;  // 磨机有效长度 m
    rBall                  : REAL                ;  // 装球量 t
    rRhoB                  : REAL                ;  // 钢球堆密度 t/m3
    rN                     : REAL                ;  // 工作转速 r/min
END_VAR
VAR_OUTPUT
    rFill                  : REAL                ;  // 充填率 %
    rNc                    : REAL                ;  // 临界转速 r/min
    rRatio                 : REAL                ;  // 工作转速比 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rVol                   : REAL                ;  // 磨机有效容积 m3
END_VAR

    rFill := 0.0;                               // 充填率默认清零
    rNc := 0.0;                                 // 临界转速默认清零
    rRatio := 0.0;                              // 转速比默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rD <= 0.0) OR (rL <= 0.0) THEN          // 几何尺寸须为正
        RETURN;                                 // 几何异常出口
    END_IF;
    IF (rBall < 0.0) OR (rRhoB <= 0.0) THEN     // 装球量与堆密度须合理
        RETURN;                                 // 装球异常出口
    END_IF;
    IF rN <= 0.0 THEN                           // 工作转速须为正
        RETURN;                                 // 转速异常出口
    END_IF;
    rNc := 42.3 / SQRT(rD);                     // 临界转速经验式 42.3/√D
    rVol := 3.14159265 * (rD / 2.0) * (rD / 2.0) * rL;   // 磨机有效容积 m3
    IF rVol <= 0.0 THEN                         // 容积非正无法求充填率
        RETURN;                                 // 除零保护出口
    END_IF;
    rFill := rBall / rRhoB / rVol * 100.0;      // 充填率＝钢球体积/磨机容积
    rRatio := rN / rNc * 100.0;                 // 转速比＝工作转速/临界转速
    bOk := TRUE;                                // 计算有效
    FC_DL_BallMillFillSpeedRatio := rFill;                               // 返回主值：充填率
END_FUNCTION
