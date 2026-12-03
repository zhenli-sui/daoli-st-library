# -*- coding: utf-8 -*-
"""R93 enqueue: curated FisoThemes TwinCAT candidates (MIT, green zone).
Writes appended rows to 2026-11-25/candidate_queue.jsonl. No code_excerpt (signature + provenance only)."""
import json, os, hashlib

STG = r"C:\Library\_Staging_Raw\2026-11-25"
QUEUE = os.path.join(STG, "candidate_queue.jsonl")
POOL = os.path.join(STG, "_r93_pool.json")

REPO_SHA = {
    "fisothemes/FisoThemes-Common-Library-for-TwinCAT": "e90d62de245d5223f89e0beaac9ff6569c2231b8",
    "fisothemes/FisoThemes-Error-Library-for-TwinCAT": "be4e5311d7aa7ab37133c80e4964e8f2d324bcb1",
    "fisothemes/FisoThemes-Standard-Library-for-TwinCAT": "052423217e2522c0eedbfc929f926d0683152b5a",
    "fisothemes/FisoThemes-Time-Library-for-TwinCAT": "a50a9fab9181796dd1012815f9fd6f33d59aabe1",
}

# name -> (priority, extraction_point, [defense_gaps], note)
META = {
 "FB_Timer": (1, "时长计时器 暂停/恢复/清除 四态机（_bIsRunning×_bHasPaused 相序）",
   ["Clear() 在未运行时直接 RETURN，停机态清零失效（静默不动作）",
    "ElapsedTime getter 内联改写 _tElapsedTime，读操作有副作用",
    "TimeRemaining 用 MAX(_tDuration,elapsed)-elapsed 夹零，但未防御系统时钟回跳导致的 LTIME 回绕"],
   "可直接改写；LTIME() 为 TwinCAT 系内建，clean-room 时换成厂商无关时钟注入"),
 "FB_IntervalTimer": (1, "周期定时器：回调驱动的 IntervalCount 递增与漂移处理语义",
   ["触发后 _tTick:=LTIME() 为重置基准，任务超时会累积丢拍（无补触发 catch-up）",
    "回调 _ipCallback.OnTimeElapsed 在计时逻辑内同步调用，回调耗时污染下一周期",
    "IntervalCount 为 T_Size 无上限，长周期运行溢出未防御"],
   "可直接改写；接口注入式时钟优于内建 LTIME()"),
 "FB_Stopwatch": (1, "秒表：Start/Stop/Clear 三态 + 累计时长累加语义",
   ["Stop()/ElapsedTime 存在链式双赋值 `:= :=`（真实缺陷，来源可查证）",
    "ElapsedTime getter 会写 _tElapsedTime（getter 有副作用，非幂等）",
    "Clear() 只在运行时重置 _tStartTime，停机态清零后 _tStartTime 保持陈旧值"],
   "可直接改写；双赋值缺陷正是本件增量价值（作为反例测试向量）"),
 "FB_TimeSpan": (1, "时间跨度分解：天/时/分/秒/毫秒/微秒/纳秒 取模分级链",
   ["Second 用 TIME#1M（32 位 TIME 字面量）与 LTIME 混算，存在 32 位截断风险",
    "各分量统一 TO_ULINT 再模除，未校验 _tTick 为负（LTIME 为有符号）",
    "Microsecond 注释称 0..999 实为 0..999，Nanosecond 同，但未做范围断言"],
   "可直接改写；分级取模语义是 MathData 高价值补口"),
 "F_PreserveError": (1, "首错优先：Error.Code<>0 时把后续错误写入 dummy 抑制，保根因",
   ["REFERENCE TO 返回别名，调用侧若长期持有会指向 dummy 而丢失后续诊断",
    "仅判 Code<>0 不判 Message，隐式错误（Code=0 有消息）不触发抑制"],
   "可直接改写；首错优先是 DL_Base 错误链缺失语义"),
 "F_RoundToDecimalPlaces": (1, "按小数位四舍五入：EXPT(10,n) 倍率 + 截断 + 0.5 进位",
   ["★真实缺陷：LIMIT 上界误写为 LREAL_MIN（应为 LREAL_MAX），函数整体恒被夹到下限",
    "同库 F_SetDecimalPlaces 用正确上界，可交叉证明此处为复制粘贴错误",
    "nDecimalPlaces 为 USINT 未限 0..15，EXPT(10,n) 大值溢出 LREAL"],
   "★反例价值最高：可作「夹紧上下界写错」的测试向量；改写时须修 LREAL_MAX"),
 "F_SetDecimalPlaces": (1, "按小数位截断（非进位）：倍率乘-截断-除 三步",
   ["截断非四舍五入，与 F_RoundToDecimalPlaces 语义不同名近，易误用",
    "nDecimalPlaces 无上限校验，EXPT 溢出未防"],
   "可直接改写；与 Round 件成对提供，避免语义混淆"),
 "F_CreateError": (2, "错误对象构造：描述符+代码+本地高精度时间戳 三元装配",
   ["强依赖 SysTimeRtc.SysTimeRtcConvertUtcToLocal（TwinCAT 方言），不可移植",
    "UTC→本地转换失败仅取 nResult 未判错，时间戳可能为 0"],
   "黄区式借鉴：只取「描述符+码+时间戳」三元语义，实现 clean-room"),
 "F_CreateErrorFromStartRange": (2, "错误码段位分配：给定起始段 + 偏移生成不冲突错误码",
   ["同 F_CreateError 的 SysTimeRtc 方言依赖",
    "段位边界未校验（起始+偏移可越出描述符声明区间）"],
   "可借鉴「码段预留防撞」语义，是我库错误码规划缺口"),
 "FB_Error": (3, "错误对象基类：Code/Message/Timestamp 只读视图",
   ["纯装配壳零控制逻辑，增量价值仅在字段编排", "依赖 I_ErrorDescriptor 反射接口族"],
   "只借接口分层，实现自研"),
 "FB_MutableError": (3, "可变错误对象：EXTENDS FB_Error 开放 setter 子类",
   ["零 I/O 装配壳", "依赖动态创建 attribute，非标准 IEC"],
   "仅记录「只读基类+可变子类」分层范式"),
 "FB_ErrorTimestamp": (3, "错误时间戳封装：ULINT 毫秒时间基",
   ["零 I/O 装配壳，仅存 _nTimestamp", "时间基定义（UTC/本地/单调）未在声明中约束"],
   "语义窄，仅记录 ULINT 时间基选型"),
 "F_Lerp": (1, "线性插值 start+(end-start)*pct",
   ["文档称 pct 取 0..1，实现未夹紧 → 外插静默生效（超程风险）",
    "未防御 start/end 为 NaN/Inf，污染下游"],
   "可直接改写；必须补 pct 夹紧与 NaN 闸"),
 "F_GetNaN": (2, "NaN 哨兵值生成：VAR_STAT 缓存 TO_LREAL('#NaN')",
   ["TO_LREAL('#NaN') 字符串转 NaN 为厂商相关，跨平台结果不一", "无 _isnan 配套判据"],
   "可直接改写为常量哨兵 + 配套判据"),
 "F_GetInf": (2, "正无穷哨兵值生成：VAR_STAT 缓存 TO_LREAL('#Inf')",
   ["TO_LREAL('#Inf') 厂商相关", "仅正无穷，无负无穷配套"],
   "可直接改写为常量哨兵"),
 "F_DintToSize": (2, "有符号→尺寸类型钳位转换：LIMIT(0, v, DINT_MAX) 后 TO_UDINT",
   ["上界用 DINT_MAX 而非 T_Size 上界，语义错位（应夹 T_SIZE_MAX）",
    "负数静默夹 0，调用侧无法区分「真 0」与「负值被夹」"],
   "可直接改写；钳位+错误码回传是本库缺口"),
 "F_PositionToSize": (2, "位置→尺寸钳位：LIMIT(T_SIZE_MIN, pos, T_SIZE_MAX)",
   ["钳位无错误回传，越界静默", "边界常量依赖 GVL_TypeValueLimits 全局装配"],
   "可直接改写；与 DintToSize 成族，注意上界口径不一致"),
 "F_AllAreTrue": (2, "全真判据：FOR + 早退 RETURN（依赖函数返回值默认 FALSE）",
   ["早退裸 RETURN 依赖返回值默认初始化，IEC 未强制，跨厂商风险",
    "空数组返回 TRUE（空真 vacuous truth），调用侧易误判"],
   "可直接改写；空真语义是高价值测试向量"),
 "F_AllAreFalse": (2, "全假判据：FOR + 早退 RETURN",
   ["同 AllAreTrue 的裸 RETURN 依赖", "空数组返回 TRUE（空真）"],
   "可直接改写；与 AllAreTrue 成对"),
 "F_AnyAreTrue": (3, "存在真判据：任一为真即返回",
   ["裸 RETURN 依赖默认返回值", "ARRAY[*] 泛型入参未校验上下界合法性"],
   "可直接改写；低复杂度"),
 "F_AnyAreFalse": (3, "存在假判据：任一为假即返回",
   ["裸 RETURN 依赖默认返回值", "与 F_AllAreTrue 逻辑对偶，易混淆命名"],
   "可直接改写；建议改名消歧"),
 "F_SearchMemory": (2, "内存字节序列搜索：双层 FOR + 内层 EXIT 跳出不匹配",
   ["内层 EXIT 只跳出内层循环，需外层标志位才正确（实现依赖后续判断）",
    "iEnd:=Size-ValueSize 可为负，负终值 FOR 行为厂商相关",
    "入参 pAddress/pValue/ValueSize 为 0 时裸 RETURN，返回值默认 0 与「未找到」不可区分"],
   "可借鉴双层扫描+边界收缩语义；移植需换安全数组访问"),
 "F_SwapMemory": (2, "内存块交换：按 XWORD 宽块 + 尾部残字节两段处理",
   ["Size<SIZEOF(__XWORD) 时 End 为负，FOR 负终值厂商相关",
    "__XWORD 为 TwinCAT 方言类型，非标准 IEC",
    "pAddress1=pAddress2 时裸 RETURN，同类别名未拦"],
   "可借鉴「宽块+尾残」分段拷贝范式"),
 "F_Hash": (1, "MurmurHash3 内存块哈希：分块轮转 + 尾部混合",
   ["分块读取未校验块长对齐，尾块越界风险", "种子/长度入参为 0 时未定义行为"],
   "可借鉴 MurmurHash3 分块混合语义；实现 clean-room"),
 "F_GetCurrentTaskCycleTime": (3, "当前任务周期时间读取：任务索引→_TaskInfo 表查",
   ["强依赖 TwinCAT_SystemInfoVarList 全局变量（重度方言）", "非任务上下文返回 0，无错误标识"],
   "仅借「任务周期可查询」语义，实现自研"),
 "FB_PlcTaskCycleChangeDetector": (2, "任务周期变更检测：监测任务索引对应周期是否被改",
   ["依赖 initialize 构造参数指定任务索引，非标准 IEC 实例化", "变更瞬间无事件标志，仅状态位"],
   "可借鉴「周期抖动检测」语义"),
 "FB_RandomNumberGenerator": (2, "伪随机数发生器：可播种 + 多分布方法",
   ["种子为构造参数非标准 IEC 模式", "ADS-RPC 可调用方法暴露写入口，无鉴权"],
   "可借鉴可播种 PRNG 语义"),
 "FB_DiskErrorLogger": (3, "错误落盘日志器：文件路径 + 错误对象序列化",
   ["强依赖 FsCommon 文件 API（方言）", "无落盘失败回退，磁盘满静默丢弃"],
   "仅借「错误持久化」语义，实现自研"),
 "F_GetCurrentTaskIndex": (3, "当前任务索引读取（其他任务查询类件的支撑基元）",
   ["重度 TwinCAT 方言", "非任务上下文行为未定义"],
   "支撑件，低优先级"),
 "FsF_GetSize": (3, "接口对象静态内存尺寸探测：CASE 内存区 + 逐字节扫描",
   ["CASE 分支需覆盖全部 FsT_MemArea 枚举，缺省分支未防御",
    "注释自承性能密集、禁止循环调用（禁止性约束不可强制）",
    "依赖 Tc2_System.F_CheckMemoryArea 反射（方言）"],
   "仅借「内存区分类」语义"),
}

DIALECT_MAP = {
 "fisothemes/FisoThemes-Time-Library-for-TwinCAT": ["TwinCAT", "LTIME"],
 "fisothemes/FisoThemes-Error-Library-for-TwinCAT": ["TwinCAT", "SysTimeRtc"],
 "fisothemes/FisoThemes-Common-Library-for-TwinCAT": ["TwinCAT", "__SYSTEM", "GVL_TypeValueLimits"],
 "fisothemes/FisoThemes-Standard-Library-for-TwinCAT": ["TwinCAT", "Tc2_System"],
}

def main():
    pool = {c["name"]: c for c in json.load(open(POOL, encoding="utf-8"))}
    existing = set()
    for line in open(QUEUE, encoding="utf-8"):
        line = line.strip()
        if not line: continue
        try: existing.add(json.loads(line).get("name", "").lower())
        except Exception: pass
    rows = []
    for name, (pri, ep, gaps, note) in META.items():
        c = pool.get(name)
        if not c:
            print("MISS", name); continue
        if name.lower() in existing:
            print("DUP-skip", name); continue
        repo = c["repo"]
        sha = REPO_SHA[repo]
        url = "https://github.com/%s/blob/%s/%s" % (repo, sha, c["file"].replace("\\", "/"))
        sig = "; ".join("%s %s:%s" % ("IN" if i in c["inputs"] else "INOUT", i.split(":")[0], i.split(":", 1)[1])
                        for i in list(c["inputs"]) + list(c["inouts"])) or "(无输入参数)"
        row = {
            "name": name,
            "suggest_category": c["category"],
            "kind": c["kind"],
            "tier": "green",
            "license": "MIT",
            "license_class": "green",
            "license_evidence": "LICENSE 正文首行 'MIT License' / Copyright (c) 2023-2024 Goodwill Mzumala（API spdx=MIT，正文核验一致）",
            "source_url": url,
            "repo": repo,
            "commit": sha,
            "extraction_point": ep,
            "signature": sig,
            "loc": c["loc"],
            "dialect": DIALECT_MAP[repo],
            "defense_gaps": gaps,
            "dedup": {"name": "pass", "fingerprint": "pass", "semantic": "new", "fingerprint_sha1": c["fp"]},
            "priority": pri,
            "code_excerpt": None,
            "mode": "rewrite",
            "provenance": {"source_url": url, "commit_sha": sha, "license": "MIT",
                           "extraction_point": ep, "mode": "rewrite", "round": "R93"},
            "note": note,
            "round": "R93",
            "status": "candidate",
        }
        rows.append(row)
    with open(QUEUE, "a", encoding="utf-8") as f:
        for r in rows:
            f.write(json.dumps(r, ensure_ascii=False) + "\n")
    json.dump(rows, open(os.path.join(STG, "_r93_added.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    print("ENQUEUED:", len(rows))

if __name__ == "__main__":
    main()
