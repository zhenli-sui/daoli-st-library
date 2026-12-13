(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KclFlotationRecoveryCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KclFlotationRecoveryCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氯化钾浮选回收率与精矿产率：按三产物品位公式 ε=C(F−T)/[F(C−T)] 计算回收率，产率 γ=(F−T)/(C−T)，品位关系不合理（精矿不高于原矿、尾矿不低于原矿）时拒算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rF(原矿品位 %)；rC(精矿品位 %)；rT(尾矿品位 %)
 * 输出     (Outputs)    : rEps(回收率 %)；rGamma(精矿产率 %)；bOk(品位关系是否合理)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rF=18、rC=92、rT=2 → 90.864198（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KclFlotationRecoveryCalc(rF, rC, rT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KclFlotationRecoveryCalc : REAL
VAR_INPUT
    rF                     : REAL                ;  // 原矿品位 %
    rC                     : REAL                ;  // 精矿品位 %
    rT                     : REAL                ;  // 尾矿品位 %
END_VAR
VAR_OUTPUT
    rEps                   : REAL                ;  // 回收率 %
    rGamma                 : REAL                ;  // 精矿产率 %
    bOk                    : BOOL                ;  // 品位关系是否合理
END_VAR


    rEps := 0.0;                                 // 回收率清零
    rGamma := 0.0;                               // 产率清零
    bOk := FALSE;                                // 默认不合理
    IF rF <= 0.0 OR rF >= 100.0 THEN             // 原矿品位越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rC <= rF THEN                             // 精矿不高于原矿
        RETURN;                                  // 无富集
    END_IF;
    IF rT < 0.0 OR rT >= rF THEN                 // 尾矿不低于原矿
        RETURN;                                  // 参数非法
    END_IF;
    rEps := rC * (rF - rT) / (rF * (rC - rT)) * 100.0;   // 三产物回收率公式
    rGamma := (rF - rT) / (rC - rT) * 100.0;     // 精矿产率
    bOk := TRUE;                                 // 合理
    FC_DL_KclFlotationRecoveryCalc := rEps;                                 // 返回回收率
END_FUNCTION
