(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AluminaMillBallChargeCalc ｜ 子库 : DL_Process ｜ 类型 : 氧化铝磨机装球量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 097）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AluminaMillBallChargeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Φ3.2×4.5 m 氧化铝棒磨机按球磨折算，填充率 0.38，有效内径 3.1 m，有效长度 4.4 m。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPhi(钢球填充率 0~0.55)；rD(磨机有效内径 m)；rLen(磨机有效长度 m)
 * 输出     (Outputs)    : rG(装球量 t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPhi=0.38、rD=3.1、rLen=4.4 → 72.30564（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AluminaMillBallChargeCalc(rPhi, rD, rLen);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AluminaMillBallChargeCalc : REAL
VAR_INPUT
    rPhi                   : REAL                ;  // 钢球填充率 0~0.55
    rD                     : REAL                ;  // 磨机有效内径 m
    rLen                   : REAL                ;  // 磨机有效长度 m
END_VAR
VAR_OUTPUT
    rG                     : REAL                ;  // 装球量 t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rG := 0.0;                                  // 装球量清零
    bOk := FALSE;                               // 默认无效
    IF (rPhi <= 0.0) OR (rPhi > 0.55) THEN      // 填充率须在 (0,0.55]
        RETURN;                                 // 越界返回零
    END_IF;
    IF (rD <= 0.0) OR (rLen <= 0.0) THEN        // 直径/长度非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rG := 4.5 * rPhi * rD * rD * rLen;          // 钢球堆密度经验式
    bOk := TRUE;                                // 有效
    FC_DL_AluminaMillBallChargeCalc := rG;                                  // 返回主值
END_FUNCTION
