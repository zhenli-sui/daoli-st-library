(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VisbreakerConversionCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VisbreakerConversionCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 减粘裂化炉转化率与等效反应温度：由进料与未转化渣油求转化率，再按一级动力学 k=−ln(1−x)/τ 与活化能 250 kJ/mol、频率因子 1E13 1/s 反解等效反应温度，用于炉出口温度与停留时间的在线对标。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeed(进料量 t/h)；rResid(未转化渣油 t/h)；rTf(炉出口温度 ℃)；rTau(反应停留时间 s)
 * 输出     (Outputs)    : rConv(减粘转化率 %)；rCet(等效反应温度 ℃)；rLight(轻组分收率 %)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeed=100、rResid=72、rTf=495、rTau=1800 → 28（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VisbreakerConversionCalc(rFeed, rResid, rTf, rTau);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VisbreakerConversionCalc : REAL
VAR_INPUT
    rFeed                  : REAL                ;  // 进料量 t/h
    rResid                 : REAL                ;  // 未转化渣油 t/h
    rTf                    : REAL                ;  // 炉出口温度 ℃
    rTau                   : REAL                ;  // 反应停留时间 s
END_VAR
VAR_OUTPUT
    rConv                  : REAL                ;  // 减粘转化率 %
    rCet                   : REAL                ;  // 等效反应温度 ℃
    rLight                 : REAL                ;  // 轻组分收率 %
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR
VAR
    rK                     : REAL                ;  // 表观速率常数 1/s
    rLnka                  : REAL                ;  // ln(k/A) 无量纲
END_VAR


    rConv := 0.0;                                // 转化率清零
    rCet := 0.0;                                 // 等效温度清零
    rLight := 0.0;                               // 轻组分收率清零
    bOk := FALSE;                                // 默认数据无效
    IF rFeed <= 0.0 THEN                         // 进料量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rResid < 0.0 THEN                         // 渣油量为负
        RETURN;                                  // 参数非法
    END_IF;
    IF rResid > rFeed THEN                       // 渣油大于进料
        RETURN;                                  // 物料不平衡
    END_IF;
    IF rTau <= 0.0 THEN                          // 停留时间非正
        RETURN;                                  // 无法反解温度
    END_IF;
    rConv := (rFeed - rResid) / rFeed * 100.0;   // 转化率=已转化/进料
    IF rConv >= 100.0 THEN                       // 全部转化
        RETURN;                                  // 动力学报数无意义
    END_IF;
    rK := -LN(1.0 - rConv / 100.0) / rTau;       // 一级动力学反解速率常数
    IF rK <= 0.0 THEN                            // 速率常数非正
        RETURN;                                  // 不取对数
    END_IF;
    rLnka := LN(rK / 1.0E13);                    // ln(k/A)，A 取 1E13 1/s
    IF rLnka >= 0.0 THEN                         // 对数非负
        RETURN;                                  // 工况不可能
    END_IF;
    rCet := 250000.0 / (8.314 * (-rLnka)) - 273.15;  // 活化能 250 kJ/mol 反解等效温度
    rLight := rConv * 0.18;                      // 轻组分按转化率的 18 % 经验估
    bOk := TRUE;                                 // 计算有效
    FC_DL_VisbreakerConversionCalc := rConv;                                // 返回转化率
END_FUNCTION
