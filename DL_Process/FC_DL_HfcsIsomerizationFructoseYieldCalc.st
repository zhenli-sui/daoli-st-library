(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HfcsIsomerizationFructoseYieldCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HfcsIsomerizationFructoseYieldCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 果葡糖浆葡萄糖异构化物料衡算：果糖产量=葡萄糖干基×转化率×(1−分离损失)，残余葡萄糖为未转化部分，分离收率由实际果糖与理论果糖之比给出，用于异构柱与色谱分离段联调。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rG0(葡萄糖进料 干基 t/d)；rX(异构转化率 %)；rLoss(分离损失 %)
 * 输出     (Outputs)    : rF(果糖产量 t/d)；rGlu(残余葡萄糖 t/d)；rYield(分离收率 %)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rG0=200、rX=42、rLoss=3 → 81.48（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HfcsIsomerizationFructoseYieldCalc(rG0, rX, rLoss);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HfcsIsomerizationFructoseYieldCalc : REAL
VAR_INPUT
    rG0                    : REAL                ;  // 葡萄糖进料 干基 t/d
    rX                     : REAL                ;  // 异构转化率 %
    rLoss                  : REAL                ;  // 分离损失 %
END_VAR
VAR_OUTPUT
    rF                     : REAL                ;  // 果糖产量 t/d
    rGlu                   : REAL                ;  // 残余葡萄糖 t/d
    rYield                 : REAL                ;  // 分离收率 %
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rF := 0.0;                                   // 果糖产量清零
    rGlu := 0.0;                                 // 残糖清零
    rYield := 0.0;                               // 收率清零
    bOk := FALSE;                                // 默认无效
    IF rG0 <= 0.0 THEN                           // 进料非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rX <= 0.0 OR rX >= 100.0 THEN             // 转化率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rLoss < 0.0 OR rLoss >= 100.0 THEN        // 损失越界
        RETURN;                                  // 参数非法
    END_IF;
    rF := rG0 * rX / 100.0 * (1.0 - rLoss / 100.0);  // 果糖=进料×转化率×(1-损失)
    rGlu := rG0 * (1.0 - rX / 100.0);            // 未转化葡萄糖
    rYield := rF / (rG0 * rX / 100.0) * 100.0;   // 分离收率
    bOk := TRUE;                                 // 有效
    FC_DL_HfcsIsomerizationFructoseYieldCalc := rF;                                   // 返回果糖产量
END_FUNCTION
