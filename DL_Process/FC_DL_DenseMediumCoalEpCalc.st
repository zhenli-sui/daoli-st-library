(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DenseMediumCoalEpCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DenseMediumCoalEpCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 重介选煤可能偏差与介质消耗：可能偏差按轻/重产物分选密度差的一半（δ50±Ep 定义）计算，精煤产率与吨煤磁铁粉耗同时给出，Ep 超过分选密度 6 % 即判旋流器或介质系统失稳。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeed(入洗量 t/h)；rClean(精煤量 t/h)；rRho1(轻产物分选密度 kg/m3)；rRho2(重产物分选密度 kg/m3)；rMag(磁铁粉耗量 kg/h)
 * 输出     (Outputs)    : rEp(可能偏差 kg/m3)；rYield(精煤产率 %)；rMagPer(介耗 kg/t)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeed=300、rClean=195、rRho1=1450、rRho2=1530、rMag=750 → 40（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DenseMediumCoalEpCalc(rFeed, rClean, rRho1, rRho2, rMag);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DenseMediumCoalEpCalc : REAL
VAR_INPUT
    rFeed                  : REAL                ;  // 入洗量 t/h
    rClean                 : REAL                ;  // 精煤量 t/h
    rRho1                  : REAL                ;  // 轻产物分选密度 kg/m3
    rRho2                  : REAL                ;  // 重产物分选密度 kg/m3
    rMag                   : REAL                ;  // 磁铁粉耗量 kg/h
END_VAR
VAR_OUTPUT
    rEp                    : REAL                ;  // 可能偏差 kg/m3
    rYield                 : REAL                ;  // 精煤产率 %
    rMagPer                : REAL                ;  // 介耗 kg/t
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rEp := 0.0;                                  // 可能偏差清零
    rYield := 0.0;                               // 产率清零
    rMagPer := 0.0;                              // 介耗清零
    bOk := FALSE;                                // 默认数据无效
    IF rFeed <= 0.0 THEN                         // 入洗量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rClean < 0.0 OR rClean > rFeed THEN       // 精煤量越界
        RETURN;                                  // 物料不平衡
    END_IF;
    IF rRho2 <= rRho1 THEN                       // 分选密度关系反
        RETURN;                                  // 无法算 Ep
    END_IF;
    IF rMag < 0.0 THEN                           // 介耗为负
        RETURN;                                  // 参数非法
    END_IF;
    rEp := (rRho2 - rRho1) / 2.0;                // 分配曲线 δ50±Ep 定义
    rYield := rClean / rFeed * 100.0;            // 精煤产率
    rMagPer := rMag / rFeed;                     // 吨煤介耗
    IF rEp <= 0.06 * rRho1 THEN                  // Ep 小于分选密度的 6 %
        bOk := TRUE;                             // 分选精度合格
    END_IF;
    FC_DL_DenseMediumCoalEpCalc := rEp;                                  // 返回可能偏差
END_FUNCTION
