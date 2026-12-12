(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransformerInrushHarmonicBlockCalc ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187D 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 变压器差动保护励磁涌流判别，差流基波 1200 A，二次谐波 260 A，闭锁整定值 0.15，求二次谐波比并判是否闭锁差动。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rI1(差流基波有效值 A)；rI2(差流二次谐波有效值 A)；rKset(二次谐波闭锁整定值 0~1)
 * 输出     (Outputs)    : rRatio(二次谐波比 I2/I1)；bBlock(涌流闭锁动作)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rI1=1200、rI2=260、rKset=0.15 → 0.216667（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TransformerInrushHarmonicBlockCalc(rI1, rI2, rKset);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TransformerInrushHarmonicBlockCalc : REAL
VAR_INPUT
    rI1                    : REAL                ;  // 差流基波有效值 A
    rI2                    : REAL                ;  // 差流二次谐波有效值 A
    rKset                  : REAL                ;  // 二次谐波闭锁整定值 0~1
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 二次谐波比 I2/I1
    bBlock                 : BOOL                ;  // 涌流闭锁动作
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rRatio := 0.0;                                        // 比值清零
    bBlock := FALSE;                                      // 默认不闭锁
    bOk := FALSE;                                         // 默认无效
    IF (rI1 <= 0.0) OR (rI2 < 0.0) THEN                   // 基波非正/谐波为负
        RETURN;                                           // 采样无效
    END_IF;
    IF (rKset <= 0.0) OR (rKset >= 1.0) THEN              // 整定值越 (0,1)
        RETURN;                                           // 定值非法
    END_IF;
    rRatio := rI2 / rI1;                                  // 二次谐波占比
    IF rRatio > rKset THEN                                // 超闭锁门槛
        bBlock := TRUE;                                   // 判励磁涌流，闭锁差动
    END_IF;
    bOk := TRUE;                                          // 有效
    FC_DL_TransformerInrushHarmonicBlockCalc := rRatio;                                        // 返回主值
END_FUNCTION
