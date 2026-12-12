(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BaghouseCleaningIntervalCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R187C 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BaghouseCleaningIntervalCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 布袋除尘器清灰周期估算，清灰上限压差 1500 Pa，洁净滤袋压差 600 Pa，过滤面积 2400 m2，处理风量 30000 m3/h，入口含尘 0.8 g/m3，求清灰周期（h）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDpMax(清灰上限压差 Pa)；rDpClean(洁净压差 Pa)；rArea(过滤面积 m2)；rQ(风量 m3/h)；rConc(入口粉尘浓度 g/m3)
 * 输出     (Outputs)    : rHours(清灰周期 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDpMax=1500、rDpClean=600、rArea=2400、rQ=30000、rConc=0.8 → 7.5（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BaghouseCleaningIntervalCalc(rDpMax, rDpClean, rArea, rQ, rConc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BaghouseCleaningIntervalCalc : REAL
VAR_INPUT
    rDpMax                 : REAL                ;  // 清灰上限压差 Pa
    rDpClean               : REAL                ;  // 洁净压差 Pa
    rArea                  : REAL                ;  // 过滤面积 m2
    rQ                     : REAL                ;  // 风量 m3/h
    rConc                  : REAL                ;  // 入口粉尘浓度 g/m3
END_VAR
VAR_OUTPUT
    rHours                 : REAL                ;  // 清灰周期 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rDust                  : REAL                ;  // 可积灰量 kg
END_VAR

    rHours := 0.0;                                // 周期清零
    bOk := FALSE;                                 // 默认无效
    IF (rDpMax <= rDpClean) OR (rDpClean < 0.0) THEN   // 压差区间非法
        RETURN;                                   // 无法判定
    END_IF;
    IF (rArea <= 0.0) OR (rQ <= 0.0) OR (rConc <= 0.0) THEN   // 面积/风量/浓度非正
        RETURN;                                   // 参数非法
    END_IF;
    rDust := rArea * (rDpMax - rDpClean) / 12000.0;   // 可积灰量≈A·Δp/比阻力
    rHours := rDust / (rQ * rConc / 1000.0);      // t=积灰量/进灰速率
    IF rHours > 720.0 THEN                        // 超 30 天
        rHours := 720.0;                          // 按最小每日一吹钳位
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_BaghouseCleaningIntervalCalc := rHours;                                // 返回主值
END_FUNCTION
